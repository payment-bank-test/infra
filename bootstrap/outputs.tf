output "state_bucket" {
  description = "Bucket que usan las demás configuraciones como backend."
  value       = aws_s3_bucket.state.id
}
