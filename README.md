# aws-s3-express-bucket

Nullstone module to create a private S3 Express One Zone bucket.

S3 Express offers single-digit millisecond access, but keeps data in one availability zone.
Use `nullstone/aws-s3-bucket` for data that must survive the loss of a zone.

## Availability zone

The bucket is placed in the first private subnet of the connected `network` that is in a zone with S3 Express.
If no private subnet is in a supported zone, the plan fails.

The zone is chosen once. Later changes to the network do not move the bucket.

## Network access

By default, private apps reach the bucket through the NAT Gateway.
To use a free gateway endpoint instead, set `s3express` to `true` in `vpc_endpoints` on `nullstone/aws-network`.
On an existing VPC, create the `com.amazonaws.<region>.s3express` gateway endpoint yourself.

## Encryption

By default, the bucket is encrypted with S3-managed keys.
Connect a `kms_key` datastore to use your own key.
AWS allows only one customer-managed key for the life of a bucket, so switching keys later fails.

## Lifecycle policies

By default, objects are kept until they are deleted explicitly.
Set `lifecycle_policies` to delete objects a number of days after they were created, or to abort incomplete multipart uploads.

```hcl
lifecycle_policies = [
  {
    id         = "expire-tmp"
    filter     = { prefix = "tmp/" }
    expiration = { days = 1 }
  },
  {
    id                                     = "abort-uploads"
    abort_incomplete_multipart_upload_days = 7
  },
]
```

The format matches `lifecycle_policies` on `nullstone/aws-s3-bucket`.
S3 Express supports only part of it: a policy can filter by prefix and object size, expire by days, and abort multipart uploads.
A policy that uses tags, dates, transitions, or noncurrent versions fails the plan.

## Using the bucket

Add the `nullstone/aws-s3-express-access` capability to an app.
`nullstone/aws-s3-access` does not work with this bucket.

S3 Express does not support versioning, event notifications, or object tags.
