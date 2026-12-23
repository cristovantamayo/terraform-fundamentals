'use strict'

const { S3Client, GetObjectCommand } = require('@aws-sdk/client-s3')
const { SNSClient, PublishCommand } = require('@aws-sdk/client-sns')
const Joi = require('joi')

const s3Client = new S3Client({})
const snsClient = new SNSClient({})

const schema = Joi.object().keys({
    TodoId: Joi.string().required(),
    Task: Joi.string().required(),
    Done: Joi.string()
})

const getFileContent = async (s3, bucket, filename) => {
    const params = {
        Bucket: bucket,
        Key: decodeURIComponent(filename.replace(/\+/g, ' '))
    }

    const file = await s3.send(new GetObjectCommand(params))
    const body = await file.Body.transformToString('utf-8')
    return JSON.parse(body)
}

const isItemValid = (data) => {
    const isValid = schema.validate(data)
    return isValid.error === undefined
}

const publish = async (sns, payload) => {
    const { message, subject, topic } = payload
    const params = {
        Message: message,
        Subject: subject,
        TopicArn: topic
    }

    try {
        await sns.send(new PublishCommand(params))
        console.log(`Message published: ${message}`)
        return true
    } catch (error) {
        console.error(error)
        return false
    }
}

exports.handler = async (event) => {
    if (process.env.DEBUG) {
        console.log(`Received event: ${JSON.stringify(event)}`)
    }

    const topicArn = event.topicArn || process.env.TOPIC_ARN
    if (!topicArn) {
        throw new Error('No topic defined.')
    }

    const { s3 } = event.Records[0]
    const content = await getFileContent(s3Client, s3.bucket.name, s3.object.key)
    let count = 0

    for (const item of content) {
        if (!isItemValid(item)) {
            console.log(`Invalid item found: ${JSON.stringify(item)}`)
            return false
        }

        await publish(snsClient, {
            message: JSON.stringify(item),
            subject: 'Data from S3',
            topic: topicArn
        })

        count++
    }

    return `Published ${count} messages to the Topic.`
}
