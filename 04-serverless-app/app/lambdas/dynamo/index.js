'use strict'

const { DynamoDBClient } = require('@aws-sdk/client-dynamodb')
const {
    DynamoDBDocumentClient,
    DeleteCommand,
    ScanCommand,
    PutCommand,
    UpdateCommand
} = require('@aws-sdk/lib-dynamodb')

const dynamo = DynamoDBDocumentClient.from(new DynamoDBClient({}))

const normalizeEvent = (event) => {
    // SNS
    if (event.Records) {
        return {
            method: 'POST',
            data: JSON.parse(event.Records[0].Sns.Message),
            querystring: null
        }
    }

    // API Gateway (REST API v1 e HTTP API v2)
    return {
        method: event.httpMethod || event.requestContext?.http?.method,
        data: event.body ? JSON.parse(event.body) : null,
        querystring: event.queryStringParameters
    }
}

exports.handler = async (event) => {
    if (process.env.DEBUG) {
        console.log(`Received event: ${JSON.stringify(event)}`)
    }

    const table = event.table || process.env.TABLE
    if (!table) {
        throw new Error('No table name defined.')
    }

    const { method, data, querystring } = normalizeEvent(event)
    const params = { TableName: table }

    let res
    let err

    try {
        switch (method) {
            case 'DELETE':
                res = await dynamo.send(
                    new DeleteCommand({ ...params, Key: { TodoId: querystring.todoid } })
                )
                break
            case 'GET':
                res = await dynamo.send(new ScanCommand(params))
                break
            case 'POST':
                res = await dynamo.send(new PutCommand({ ...params, Item: data }))
                break
            case 'PUT':
                res = await dynamo.send(
                    new UpdateCommand({
                        TableName: table,
                        Key: { TodoId: querystring.todoid },
                        UpdateExpression: 'set #a = :x',
                        ExpressionAttributeNames: { '#a': 'Done' },
                        ExpressionAttributeValues: { ':x': data.Done }
                    })
                )
                break
            default:
                err = new Error(`Unsupported method "${method}"`)
        }
    } catch (error) {
        err = new Error(error.message)
    }

    return {
        statusCode: err ? 500 : 200,
        body: err ? err.message : JSON.stringify(res),
        headers: {
            'Content-Type': 'application/json'
        }
    }
}
