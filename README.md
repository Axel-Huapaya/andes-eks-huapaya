# Andes Market en Amazon EKS (S09 · AP7)

Tienda de 3 capas (frontend Nginx, API FastAPI, PostgreSQL) en Amazon EKS, con infraestructura en Terraform.

**Autor:** Axel Victor Huapaya Huari
**Video:** PENDIENTE (pegar enlace)
**Informe:** `docs/informe.pdf`

![Arquitectura](docs/arquitectura.png)

| Carpeta | Contenido |
| --- | --- |
| `infra/` | VPC, EKS, node group, IRSA, add-ons, ECR, OIDC de GitHub y Budget |
| `apps/` | Código y Dockerfile de `api` y `frontend` |
| `k8s/` | Manifiestos del namespace `andes-prod` |
| `.github/workflows/` | Pipeline de build, push y despliegue |
| `load-test/` | Prueba de carga con k6 |
| `scripts/` | Crear, probar, recolectar evidencias y destruir |

## Requisitos

AWS CLI v2 autenticado, Terraform >= 1.6, kubectl, Helm 3, Docker, k6, Git y Bash (en Windows: Git Bash).

## Crear todo

```bash
cp infra/terraform.tfvars.example infra/terraform.tfvars   # completar los datos
bash scripts/up.sh
```

Después, en GitHub: *Settings > Secrets and variables > Actions > Variables*, crear `AWS_ROLE_ARN` con el valor que imprime el script.

## Pruebas (en este orden)

```bash
bash scripts/evidencias.sh          # fases 1 a 6
bash scripts/fase7-hpa.sh           # HPA con carga
bash scripts/fase8-actualizacion.sh # actualización, fallo y rollback
bash scripts/preguntas.sh           # preguntas 2 y 3
# fase 9: hacer un push a main y luego
bash scripts/logs.sh
```

La contraseña de la base de datos se genera en el clúster y no está en el repositorio.

## Destruir todo

```bash
bash scripts/down.sh
```

Luego borrar la variable `AWS_ROLE_ARN` en GitHub.
