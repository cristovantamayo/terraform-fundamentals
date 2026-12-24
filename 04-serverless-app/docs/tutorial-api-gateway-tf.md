---
title: AWS API Gateway REST API com Terraform (Cognito, Lambda Proxy e Stage)
tags: [terraform, aws, api-gateway, cognito, serverless, iac]
stack: ["Terraform 1.17+", "AWS Provider 6.x", "API Gateway REST API (REGIONAL)"]
---

# Guia Prático: Implementando `api_gateway.tf` no Terraform

Guia de referência passo a passo para construir `04-serverless-app/terraform/api_gateway.tf` do zero, entendendo o papel de cada recurso, como a autenticação com **Amazon Cognito** é aplicada e como o deploy e o stage são gerenciados no Terraform.

---

## 1. Arquitetura e Mapa de Dependências

Este arquivo expõe o endpoint HTTP `/v1/todos` por meio de uma **REST API Regional**, protege as requisições com um **Cognito User Pool Authorizer**, encaminha o tráfego via **Lambda Proxy Integration** (`AWS_PROXY`) para a função `dynamo` e publica a API no stage `dev`:

```mermaid
flowchart TD
  Client["Cliente HTTP (curl / Postman / Frontend)"] -->|"Authorization: id_token"| Stage["Stage: dev (/v1/todos)"]
  Stage --> Deploy["Deployment (triggers + create_before_destroy)"]
  Deploy --> API["REST API: Todos (REGIONAL)"]
  API --> Auth["Authorizer: CognitoUserPoolAuthorizer"]
  Auth -.->|"valida JWT"| Cognito["Cognito User Pool"]
  API --> Method["Method: ANY /v1/todos"]
  Method --> Integ["Integration: AWS_PROXY (POST)"]
  Integ -->|"invoke_arn"| Lambda["Lambda: dynamo"]
  Lambda --> DDB["DynamoDB: Todos"]
```

### Referências externas utilizadas

O `api_gateway.tf` consome recursos e variáveis definidos em outros arquivos do módulo e fornece a base para a permissão da Lambda e os outputs:

| Arquivo | Símbolos consumidos / fornecidos |
| :--- | :--- |
| `variables.tf` | `var.service_name` |
| `locals.tf` | `local.common_tags` |
| `cognito.tf` | `aws_cognito_user_pool.this.arn` |
| `lambda.tf` | `aws_lambda_function.dynamo.invoke_arn` (e recebe `aws_api_gateway_rest_api.this.execution_arn`) |
| `outputs.tf` | `aws_api_gateway_stage.this.invoke_url` |

---

## 2. Passo 1 — Criar a REST API (`aws_api_gateway_rest_api`)

O primeiro bloco cria o contêiner raiz da REST API no Amazon API Gateway:

```hcl
resource "aws_api_gateway_rest_api" "this" {
  name                 = var.service_name
  security_policy      = "SecurityPolicy_TLS13_1_2_PFS_PQ_2025_09"
  endpoint_access_mode = "BASIC"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = local.common_tags
}
```

**Como cada parte funciona:**
- `name = var.service_name`: define o nome da API (`Todos`).
- `security_policy` e `endpoint_access_mode`: definem a política TLS 1.3 aprimorada e o modo de acesso `BASIC` exigido pela AWS para políticas da família `SecurityPolicy_*`.
- `endpoint_configuration.types = ["REGIONAL"]`: cria o endpoint diretamente na região configurada no provider (`us-east-2`), sem provisionar uma distribuição CloudFront gerenciada por trás (`EDGE`). Isso reduz o tempo de deploy e evita dependências externas à região.
- `tags = local.common_tags`: aplica as tags padrão de governança do projeto.

---

## 3. Passo 2 — Definir a Árvore de Recursos (`/v1/todos`)

No API Gateway REST API, cada segmento de caminho da URL é declarado como um `aws_api_gateway_resource` encadeado a partir do `root_resource_id` (`/`):

```hcl
resource "aws_api_gateway_resource" "v1" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_rest_api.this.root_resource_id
  path_part   = "v1"
}

resource "aws_api_gateway_resource" "todos" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_resource.v1.id
  path_part   = "todos"
}
```

**Como cada parte funciona:**
- `v1`: tem como `parent_id` a raiz da API (`root_resource_id`), formando `/v1`.
- `todos`: tem como `parent_id` o recurso `v1`, formando o caminho completo `/v1/todos`.

---

## 4. Passo 3 — Configurar o Authorizer com Cognito (`aws_api_gateway_authorizer`)

Antes de criar o método HTTP, declaramos o autorizador que valida o token JWT emitido pelo Amazon Cognito:

```hcl
resource "aws_api_gateway_authorizer" "this" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  name          = "CognitoUserPoolAuthorizer"
  type          = "COGNITO_USER_POOLS"
  provider_arns = [aws_cognito_user_pool.this.arn]
}
```

> [!info] Como o cliente envia o token
> Em autorizadores `COGNITO_USER_POOLS`, o API Gateway valida automaticamente o JWT enviado no cabeçalho HTTP `Authorization` (o `id_token` obtido na Hosted UI do Cognito) antes mesmo de invocar a função Lambda. Requisições sem token ou com token expirado recebem `401 Unauthorized` sem gerar custo de execução na Lambda.

---

## 5. Passo 4 — Criar o Método HTTP e a Integração Lambda Proxy

### 5.1. Declarar o método `ANY` protegido pelo Cognito

```hcl
resource "aws_api_gateway_method" "any" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  resource_id   = aws_api_gateway_resource.todos.id
  authorization = "COGNITO_USER_POOLS"
  http_method   = "ANY"
  authorizer_id = aws_api_gateway_authorizer.this.id
}
```

**Como cada parte funciona:**
- `http_method = "ANY"`: aceita `GET`, `POST`, `PUT` e `DELETE` em `/v1/todos` sem precisar duplicar um método e uma integração para cada verbo HTTP — o roteamento por verbo (`event.httpMethod`) acontece dentro de `app/lambdas/dynamo/index.js`.
- `authorization = "COGNITO_USER_POOLS"` + `authorizer_id`: vincula o método ao autorizador criado no Passo 3.

### 5.2. Conectar o método à Lambda (`aws_api_gateway_integration`)

```hcl
resource "aws_api_gateway_integration" "this" {
  rest_api_id             = aws_api_gateway_rest_api.this.id
  resource_id             = aws_api_gateway_resource.todos.id
  http_method             = aws_api_gateway_method.any.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.dynamo.invoke_arn
}
```

> [!important] Por que `integration_http_method` é sempre `"POST"` com Lambda?
> Mesmo quando o cliente chama a API usando `GET`, `PUT` ou `DELETE`, a API interna de invocação da AWS Lambda só aceita requisições `POST`. O verbo original enviado pelo cliente continua preservado dentro do evento proxy em `event.httpMethod`.

**Como cada parte funciona:**
- `type = "AWS_PROXY"`: repassa toda a requisição HTTP (método, headers, query strings e body) diretamente para a Lambda e devolve exatamente o objeto `{ statusCode, headers, body }` retornado pela função.
- `uri = aws_lambda_function.dynamo.invoke_arn`: utiliza o `invoke_arn` (formato específico esperado pelo API Gateway, diferente do `arn` comum da função).

---

## 6. Passo 5 — Publicar o Deployment e o Stage (`dev`)

No API Gateway REST API, criar recursos, métodos e integrações apenas monta o rascunho da API. Para que ela fique acessível na internet, é necessário criar um **Deployment** (snapshot imutável) e associá-lo a um **Stage** (ambiente publicado):

```hcl
resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.v1.id,
      aws_api_gateway_resource.todos.id,
      aws_api_gateway_authorizer.this.id,
      aws_api_gateway_method.any.id,
      aws_api_gateway_integration.this.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "this" {
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.this.id
  stage_name    = "dev"
  tags          = local.common_tags
}
```

**Como cada parte funciona:**
- `triggers.redeployment`: calcula o hash SHA-1 dos componentes da API. Sempre que qualquer recurso, método, autorizador ou integração for alterado, o hash muda e o Terraform gera um novo deployment automaticamente (além de estabelecer a ordem implícita de dependência no grafo).
- `lifecycle.create_before_destroy = true`: cria o novo deployment e atualiza o ponteiro do stage antes de destruir o deployment anterior — sem isso, a AWS recusa apagar um deployment ainda em uso pelo stage.
- `aws_api_gateway_stage.this`: publica o snapshot no prefixo `/dev` e expõe `aws_api_gateway_stage.this.invoke_url`, utilizado em `outputs.tf`.

---

## 7. Referência Completa — `api_gateway.tf`

```hcl
resource "aws_api_gateway_rest_api" "this" {
  name                 = var.service_name
  security_policy      = "SecurityPolicy_TLS13_1_2_PFS_PQ_2025_09"
  endpoint_access_mode = "BASIC"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = local.common_tags
}

resource "aws_api_gateway_resource" "v1" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_rest_api.this.root_resource_id
  path_part   = "v1"
}

resource "aws_api_gateway_resource" "todos" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_resource.v1.id
  path_part   = "todos"
}

resource "aws_api_gateway_authorizer" "this" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  name          = "CognitoUserPoolAuthorizer"
  type          = "COGNITO_USER_POOLS"
  provider_arns = [aws_cognito_user_pool.this.arn]
}

resource "aws_api_gateway_method" "any" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  resource_id   = aws_api_gateway_resource.todos.id
  authorization = "COGNITO_USER_POOLS"
  http_method   = "ANY"
  authorizer_id = aws_api_gateway_authorizer.this.id
}

resource "aws_api_gateway_integration" "this" {
  rest_api_id             = aws_api_gateway_rest_api.this.id
  resource_id             = aws_api_gateway_resource.todos.id
  http_method             = aws_api_gateway_method.any.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.dynamo.invoke_arn
}

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.v1.id,
      aws_api_gateway_resource.todos.id,
      aws_api_gateway_authorizer.this.id,
      aws_api_gateway_method.any.id,
      aws_api_gateway_integration.this.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "this" {
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.this.id
  stage_name    = "dev"
  tags          = local.common_tags
}
```

---

## 8. Validação e Teste da API

1. **Valide, planeje e aplique o módulo:**
   ```bash
   cd 04-serverless-app/terraform
   terraform validate
   terraform plan -out=tfplan.out
   terraform apply tfplan.out
   ```
2. **Consulte os outputs gerados:**
   ```bash
   terraform output api_todos_url
   terraform output cognito_login_url
   ```
3. **Autentique e teste o endpoint `/v1/todos`:**
   - Acesse a URL retornada por `cognito_login_url`, autentique um usuário do User Pool e copie o parâmetro `id_token` da URL de redirecionamento.
   - Chame a API passando o token no header `Authorization`:
     ```bash
     curl -H "Authorization: <SEU_ID_TOKEN>" "$(terraform output -raw api_todos_url)"
     ```

> [!tip] Permissão de invocação na Lambda
> Lembre-se de que o API Gateway só consegue chamar a Lambda `dynamo` porque `lambda.tf` declara `aws_lambda_permission.dynamo` com `principal = "apigateway.amazonaws.com"` e `source_arn = "${aws_api_gateway_rest_api.this.execution_arn}/*/*"`.
