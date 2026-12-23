# infra

Infraestructura de la tienda como código (Terraform, AWS).

| Carpeta      | Crea                                                                     | Estado      |
| ------------ | ------------------------------------------------------------------------ | ----------- |
| `bootstrap/` | Bucket S3 privado, versionado y cifrado para el estado de Terraform      | Aplicado    |
| `stack/`     | Web en S3 y CloudFront, API en API Gateway y Lambda, roles de despliegue | Sin aplicar |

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
