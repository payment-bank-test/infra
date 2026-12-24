# infra

Infraestructura de la tienda como código (Terraform, AWS).

| Carpeta      | Crea                                                                      | Estado   |
| ------------ | ------------------------------------------------------------------------- | -------- |
| `bootstrap/` | Bucket S3 privado, versionado y cifrado para el estado de Terraform       | Aplicado |
| `stack/`     | Web, API y documentación en tres distribuciones; Lambda, DynamoDB y roles | Aplicado |

## Desplegado

| Qué                     | Dirección                                           |
| ----------------------- | --------------------------------------------------- |
| Tienda                  | <https://d1cgnn4sv3ibz2.cloudfront.net>             |
| API                     | <https://d1yuvdrewdegqi.cloudfront.net/v1/products> |
| Documentación de la API | <https://d39bz24p8ynysa.cloudfront.net>             |

## Uso

Requisitos: Terraform 1.10+, credenciales de AWS en un perfil local, Node 22+ y pnpm 11 (hooks y formato).

```sh
pnpm install
export AWS_PROFILE=<tu-perfil>

# Una sola vez: el bucket del estado
terraform -chdir=bootstrap init
terraform -chdir=bootstrap plan -out=tfplan
terraform -chdir=bootstrap apply tfplan
```

Todo `apply` se revisa antes a partir de su `plan`. No hay claves ni secretos en el repo.

## Calidad

| Comando         | Qué hace                                                 |
| --------------- | -------------------------------------------------------- |
| `pnpm check`    | Formato y `terraform validate`, sin credenciales         |
| `pnpm security` | gitleaks, osv-scanner, semgrep y trivy (necesita Docker) |

El estado de `bootstrap/` es local y no se versiona; si se pierde, se recupera con `terraform import`.
