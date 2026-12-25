variable "region" {
  description = "Región de AWS."
  type        = string
  default     = "us-east-2"
}

variable "name" {
  description = "Prefijo de los recursos."
  type        = string
  default     = "coffee-store"
}

variable "connect_src" {
  description = "Orígenes adicionales a los que el navegador puede conectarse (tokenización de la tarjeta)."
  type        = list(string)
  default     = []
}

# Los repos nuevos de GitHub identifican la organización y el repo con su número, además del nombre.
variable "deploy_subjects" {
  description = "Claim `sub` de OIDC que puede asumir cada rol de despliegue."
  type        = object({ api = string, web = string, docs = string })
  default = {
    api = "repo:payment-bank-test@372850333/api@1509055198:ref:refs/heads/main"
    web = "repo:payment-bank-test@372850333/web@1509055314:ref:refs/heads/main"
    # La documentación se publica desde `contracts`.
    docs = "repo:payment-bank-test@372850333/contracts@1509055100:ref:refs/heads/main"
  }
}

variable "base_fee_in_cents" {
  description = "Tarifa base de cada compra."
  type        = number
  default     = 300000
}

variable "delivery_fee_in_cents" {
  description = "Coste del envío."
  type        = number
  default     = 800000
}

variable "initial_image_tag" {
  description = "Imagen con la que se crea la función; después la actualiza el CI de `api`."
  type        = string
  default     = "33cc9daed0e17c96c8f9cdc21f792fa1c5a3f27b"
}
