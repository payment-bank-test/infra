variable "region" {
  description = "Región de AWS."
  type        = string
  default     = "us-east-2"
}

variable "state_bucket" {
  description = "Nombre (único en todo AWS) del bucket del estado."
  type        = string
  default     = "payment-bank-test-store-tfstate"
}
