---
title: AWS Lambda com Terraform (Layers, Logs e Permissões)
tags: [terraform, aws, lambda, serverless, iac]
stack: ["Terraform 1.17+", "AWS Provider 6.x", "Node.js 26 (nodejs26.x / arm64)"]
---

# Guia Prático: Implementando `lambda.tf` no Terraform

Guia de referência passo a passo para construir `04-serverless-app/terraform/lambda.tf` do zero, entendendo o papel de cada recurso, sua ordem de criação e como ele se integra ao restante da arquitetura serverless.

---

## 1. Arquitetura e Mapa de Dependências

Este arquivo provisiona duas funções Lambda em **Node.js 26 (`arm64`)**, uma **Lambda Layer** com a biblioteca `joi`, os **CloudWatch Log Groups** com retenção controlada e as **permissões de invocação** para S3, SNS e API Gateway:

```mermaid
flowchart TD
  S3["S3 Bucket (todo)"] -->|"aws_lambda_permission.s3"| L1["Lambda: s3"]
  Layer["Layer: joi-layer"] -.-> L1
  L1 -->|"sns:Publish"| SNS["SNS Topic"]
  L1 -->|"logs"| CW1["Log Group: /aws/lambda/s3"]
  SNS -->|"aws_lambda_permission.sns"| L2["Lambda: dynamo"]
  APIGW["API Gateway"] -->|"aws_lambda_permission.dynamo"| L2
  L2 -->|"CRUD"| DDB["DynamoDB: Todos"]
  L2 -->|"logs"| CW2["Log Group: /aws/lambda/dynamo"]
```

### Referências externas utilizadas

O `lambda.tf` se apoia em recursos e `locals` definidos em outros arquivos do mesmo módulo:

| Arquivo | Símbolos consumidos |
| :--- | :--- |
| `locals.tf` | `local.lambdas_path`, `local.layers_path`, `local.layer_name`, `local.common_tags` |
| `iam.tf` | `aws_iam_role.s3`, `aws_iam_role.dynamo`, `data.aws_caller_identity.current`, `data.aws_region.current` |
| `dynamodb.tf` | `aws_dynamodb_table.this` |
| `s3.tf` | `aws_s3_bucket.todo` |
| `sns.tf` | `aws_sns_topic.this` |

---

## 2. Passo 1 — Build e Publicação da Lambda Layer (`joi`)

A Lambda `s3` utiliza a biblioteca `joi` para validar o JSON lido do bucket. Como o runtime `nodejs26.x` já inclui o AWS SDK v3, mas não inclui bibliotecas de terceiros, empacotamos o `joi` em uma **Lambda Layer** separada.

> [!info] Convenção de diretório para Layers Node.js na AWS
> A AWS Lambda procura pacotes Node.js no caminho `nodejs/node_modules` dentro do `.zip` da Layer. Por isso o `package.json` fica em `app/layers/nodejs/` e o comando `zip` empacota a pasta `nodejs`.

### 2.1. Automatizar o build com `terraform_data`

Adicione o bloco responsável por instalar as dependências de produção e gerar o `.zip` apenas quando o `package.json` mudar:

```hcl
resource "terraform_data" "build_lambda_layers" {
  triggers_replace = {
    layer_build = filemd5("${local.layers_path}/package.json")
  }

  provisioner "local-exec" {
    working_dir = local.layers_path
    command     = "npm install --omit=dev && cd .. && rm -f ${local.layer_name} && zip -9 -r --quiet ${local.layer_name} nodejs"
  }
}
```

**Como cada parte funciona:**
- `terraform_data`: recurso nativo do Terraform usado para executar automações de build sem depender de providers externos.
- `triggers_replace` + `filemd5(...)`: recalcula o hash do `package.json`; se nada mudou, o `local-exec` não roda de novo.
- `npm install --omit=dev`: instala somente dependências de runtime, mantendo o pacote enxuto.
- `rm -f ${local.layer_name} && zip -9 -r --quiet ${local.layer_name} nodejs`: remove qualquer `.zip` anterior e compacta exclusivamente o diretório `nodejs/`.

### 2.2. Publicar a versão da Layer na AWS

Logo abaixo, declare o recurso que envia o `.zip` gerado para o serviço AWS Lambda:

```hcl
resource "aws_lambda_layer_version" "joi" {
  layer_name               = "joi-layer"
  description              = "Joi schema validation library"
  filename                 = "${local.layers_path}/../${local.layer_name}"
  compatible_runtimes      = ["nodejs26.x"]
  compatible_architectures = ["x86_64", "arm64"]

  lifecycle {
    replace_triggered_by = [terraform_data.build_lambda_layers]
  }

  depends_on = [terraform_data.build_lambda_layers]
}
```

**Como cada parte funciona:**
- `compatible_runtimes` e `compatible_architectures`: garantem que a Layer possa ser anexada a funções `nodejs26.x` rodando tanto em `arm64` quanto em `x86_64`.
- `depends_on`: garante que o `.zip` já exista no disco antes do upload.
- `lifecycle.replace_triggered_by`: força o Terraform a publicar uma nova versão da Layer automaticamente sempre que `terraform_data.build_lambda_layers` for recriado por alteração no `package.json`.

---

## 3. Passo 2 — Empacotamento, Logs e Função da Lambda `s3`

A Lambda `s3` lê o arquivo enviado ao bucket, valida cada item com `joi` e publica os itens válidos no tópico SNS.

### 3.1. Gerar o artefato `.zip` e criar o Log Group

```hcl
# --------------- S3 Lambda --------------------

data "archive_file" "s3" {
  type        = "zip"
  source_file = "${local.lambdas_path}/s3/index.js"
  output_path = "${path.module}/files/s3-artefact.zip"
}

resource "aws_cloudwatch_log_group" "s3" {
  name              = "/aws/lambda/s3"
  retention_in_days = 14
  tags              = local.common_tags
}
```

**Como cada parte funciona:**
- `data "archive_file"`: compacta `index.js` localmente e expõe o caminho (`output_path`) e o hash SHA-256 (`output_base64sha256`). O prefixo `${path.module}` garante que o caminho funcione independentemente do diretório de onde você executa o `terraform`.
- `aws_cloudwatch_log_group`: cria o grupo de logs `/aws/lambda/<function_name>` explicitamente sob gestão do Terraform com retenção de 14 dias. Sem isso, a Lambda cria o grupo com retenção infinita e ele permanece na conta após o `terraform destroy`.

### 3.2. Declarar a função Lambda `s3`

```hcl
resource "aws_lambda_function" "s3" {
  function_name = "s3"
  handler       = "index.handler"
  role          = aws_iam_role.s3.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.s3.output_path
  source_code_hash = data.archive_file.s3.output_base64sha256

  timeout     = 30
  memory_size = 128

  layers = [aws_lambda_layer_version.joi.arn]

  environment {
    variables = {
      TOPIC_ARN = aws_sns_topic.this.arn
    }
  }

  depends_on = [aws_cloudwatch_log_group.s3]

  tags = local.common_tags
}
```

**Como cada parte funciona:**
- `handler = "index.handler"`: aponta para `exports.handler` dentro do arquivo `index.js`.
- `role = aws_iam_role.s3.arn`: vincula a execution role (definida em `iam.tf`) que concede `s3:GetObject`, `sns:Publish` e escrita de logs.
- `architectures = ["arm64"]`: executa em AWS Graviton2, reduzindo o custo por milissegundo com melhor desempenho para Node.js.
- `source_code_hash`: permite ao Terraform detectar mudanças no conteúdo de `index.js` e atualizar o código da Lambda no próximo `apply`.
- `timeout = 30` e `memory_size = 128`: define margem confortável para *cold start*, leitura do S3 e publicações no SNS (o padrão da AWS é apenas 3 segundos).
- `layers`: anexa a Layer `joi` publicada no Passo 1.
- `environment.variables.TOPIC_ARN`: injeta dinamicamente o ARN do tópico SNS para o código ler via `process.env.TOPIC_ARN`.
- `depends_on`: garante que o Log Group com retenção de 14 dias já exista antes de qualquer execução da função.

---

## 4. Passo 3 — Permissão de Invocação da Lambda `s3` pelo S3

```hcl
resource "aws_lambda_permission" "s3" {
  statement_id   = "AllowExecutionFromS3Bucket"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.s3.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.todo.arn
  source_account = data.aws_caller_identity.current.account_id
}
```

> [!important] Diferença entre IAM Role e `aws_lambda_permission`
> - **IAM Role (`role`):** define o que a função Lambda tem permissão de **chamar** (ex.: ler S3, publicar SNS).
> - **`aws_lambda_permission` (resource-based policy):** define quem tem permissão de **invocar** a função Lambda (ex.: S3, SNS, API Gateway).

**Por que `source_account` é essencial aqui:**
- O ARN de um bucket S3 (`arn:aws:s3:::nome`) não inclui o Account ID. Informar `source_account` junto com `source_arn` protege contra *confused deputy*, garantindo que apenas o bucket pertencente à sua conta AWS possa disparar a Lambda.

---

## 5. Passo 4 — Empacotamento, Logs e Função da Lambda `dynamo`

A Lambda `dynamo` recebe eventos tanto do **API Gateway** (HTTP CRUD) quanto do **SNS** (inserção assíncrona vinda do S3) e persiste os itens na tabela DynamoDB.

```hcl
# --------------- DynamoDB Lambda --------------------

data "archive_file" "dynamo" {
  type        = "zip"
  source_file = "${local.lambdas_path}/dynamo/index.js"
  output_path = "${path.module}/files/dynamo-artefact.zip"
}

resource "aws_cloudwatch_log_group" "dynamo" {
  name              = "/aws/lambda/dynamo"
  retention_in_days = 14
  tags              = local.common_tags
}

resource "aws_lambda_function" "dynamo" {
  function_name = "dynamo"
  handler       = "index.handler"
  role          = aws_iam_role.dynamo.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.dynamo.output_path
  source_code_hash = data.archive_file.dynamo.output_base64sha256

  timeout     = 30
  memory_size = 128

  environment {
    variables = {
      TABLE = aws_dynamodb_table.this.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.dynamo]

  tags = local.common_tags
}
```

**Particularidades em relação à Lambda `s3`:**
- **Não usa `layers`:** `dynamo/index.js` importa apenas `@aws-sdk/client-dynamodb` e `@aws-sdk/lib-dynamodb`, ambos já embutidos no runtime `nodejs26.x`.
- **Variável `TABLE`:** recebe `aws_dynamodb_table.this.name` (de `dynamodb.tf`), lida em runtime via `process.env.TABLE`.

---

## 6. Passo 5 — Permissões de Invocação da Lambda `dynamo`

Como a Lambda `dynamo` possui duas origens de evento distintas, criamos duas permissões separadas:

```hcl
resource "aws_lambda_permission" "dynamo" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "apigateway.amazonaws.com"
  # TODO: Restringir para "${aws_api_gateway_rest_api.<api>.execution_arn}/*/*" quando api_gateway.tf for criado
  source_arn = "arn:aws:execute-api:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*/*"
}

resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.this.arn
}
```

**Como cada parte funciona:**
- `data.aws_region.current.region` e `data.aws_caller_identity.current.account_id`: resolvem dinamicamente a região e a conta do provider ativo, evitando valores hardcoded no ARN do API Gateway.
- `aws_lambda_permission.dynamo`: autoriza o API Gateway da sua conta/região a invocar a função (quando o recurso do API Gateway existir, substitua o `source_arn` pelo `execution_arn` específico da API).
- `aws_lambda_permission.sns`: autoriza exclusivamente o tópico `aws_sns_topic.this` a invocar a Lambda (o ARN do SNS já embute região e Account ID).

---

## 7. Referência Completa — `lambda.tf`

```hcl
resource "terraform_data" "build_lambda_layers" {
  triggers_replace = {
    layer_build = filemd5("${local.layers_path}/package.json")
  }

  provisioner "local-exec" {
    working_dir = local.layers_path
    command     = "npm install --omit=dev && cd .. && rm -f ${local.layer_name} && zip -9 -r --quiet ${local.layer_name} nodejs"
  }
}

resource "aws_lambda_layer_version" "joi" {
  layer_name               = "joi-layer"
  description              = "Joi schema validation library"
  filename                 = "${local.layers_path}/../${local.layer_name}"
  compatible_runtimes      = ["nodejs26.x"]
  compatible_architectures = ["x86_64", "arm64"]

  lifecycle {
    replace_triggered_by = [terraform_data.build_lambda_layers]
  }

  depends_on = [terraform_data.build_lambda_layers]
}

# --------------- S3 Lambda --------------------

data "archive_file" "s3" {
  type        = "zip"
  source_file = "${local.lambdas_path}/s3/index.js"
  output_path = "${path.module}/files/s3-artefact.zip"
}

resource "aws_cloudwatch_log_group" "s3" {
  name              = "/aws/lambda/s3"
  retention_in_days = 14
  tags              = local.common_tags
}

resource "aws_lambda_function" "s3" {
  function_name = "s3"
  handler       = "index.handler"
  role          = aws_iam_role.s3.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.s3.output_path
  source_code_hash = data.archive_file.s3.output_base64sha256

  timeout     = 30
  memory_size = 128

  layers = [aws_lambda_layer_version.joi.arn]

  environment {
    variables = {
      TOPIC_ARN = aws_sns_topic.this.arn
    }
  }

  depends_on = [aws_cloudwatch_log_group.s3]

  tags = local.common_tags
}

resource "aws_lambda_permission" "s3" {
  statement_id   = "AllowExecutionFromS3Bucket"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.s3.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.todo.arn
  source_account = data.aws_caller_identity.current.account_id
}

# --------------- DynamoDB Lambda --------------------

data "archive_file" "dynamo" {
  type        = "zip"
  source_file = "${local.lambdas_path}/dynamo/index.js"
  output_path = "${path.module}/files/dynamo-artefact.zip"
}

resource "aws_cloudwatch_log_group" "dynamo" {
  name              = "/aws/lambda/dynamo"
  retention_in_days = 14
  tags              = local.common_tags
}

resource "aws_lambda_function" "dynamo" {
  function_name = "dynamo"
  handler       = "index.handler"
  role          = aws_iam_role.dynamo.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.dynamo.output_path
  source_code_hash = data.archive_file.dynamo.output_base64sha256

  timeout     = 30
  memory_size = 128

  environment {
    variables = {
      TABLE = aws_dynamodb_table.this.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.dynamo]

  tags = local.common_tags
}

resource "aws_lambda_permission" "dynamo" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "apigateway.amazonaws.com"
  # TODO: Restringir para "${aws_api_gateway_rest_api.<api>.execution_arn}/*/*" quando api_gateway.tf for criado
  source_arn = "arn:aws:execute-api:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*/*"
}

resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.this.arn
}
```

---

## 8. Preparação e Execução

1. **Inicialize o `package.json` da Layer:**
   ```bash
   mkdir -p 04-serverless-app/app/layers/nodejs
   cd 04-serverless-app/app/layers/nodejs
   npm init -y
   npm install joi
   ```
2. **Garanta que `s3.tf` (`aws_s3_bucket.todo`) e `sns.tf` (`aws_sns_topic.this`) estejam declarados no módulo.**
3. **Valide, planeje e aplique:**
   ```bash
   cd 04-serverless-app/terraform
   terraform validate
   terraform plan -out=tfplan.out
   terraform apply tfplan.out
   ```

> [!tip] Limpeza no Git
> Adicione `app/layers/nodejs/node_modules/`, `app/layers/*.zip` e `terraform/files/` ao `.gitignore` para não versionar artefatos gerados em build.
