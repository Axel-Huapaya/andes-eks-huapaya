# Andes Market en Amazon EKS (S09 · AP7)

Tienda de 3 capas (frontend Nginx, API FastAPI, PostgreSQL) en Amazon EKS, con infraestructura en Terraform.

**Autor:** Axel Victor Huapaya Huari
**Video:** [Ver video de la práctica](https://drive.google.com/file/d/1QOQs_i3ZD1scTYxBdFSGXAZlYQ1QVxdS/view?usp=sharing)
**Informe:** [docs/informe.pdf](docs/informe.pdf)
**Región AWS:** `us-east-2` (Ohio). Mi cuenta se creó con el registro por proyectos de AWS, que no permite usar `us-east-1`.

![Arquitectura](docs/arquitectura.png)

| Carpeta | Contenido |
| --- | --- |
| `infra/` | VPC, EKS, node group, IRSA, add-ons, ECR, OIDC de GitHub y Budget |
| `apps/` | Código y Dockerfile de `api` y `frontend` |
| `k8s/` | Manifiestos del namespace `andes-prod` |
| `.github/workflows/` | Pipeline de build, push y despliegue con OIDC |
| `load-test/` | Prueba de carga con k6 |
| `scripts/` | Crear, probar, recolectar evidencias y destruir |
| `docs/` | Informe, diagrama y evidencias |

## Requisitos

AWS CLI v2 autenticado, Terraform >= 1.6, kubectl, Docker, k6, Git y Bash (en Windows: Git Bash). Terraform instala los charts de Helm, por lo que no hace falta el binario `helm`.

## Crear todo

```bash
cp infra/terraform.tfvars.example infra/terraform.tfvars   # completar los datos
bash scripts/up.sh
```

El script crea la red, el clúster, las imágenes y la aplicación (unos 16 minutos) e imprime la URL de la tienda y `AWS_ROLE_ARN`. Después, en GitHub: *Settings > Secrets and variables > Actions > Variables*, crear `AWS_ROLE_ARN` con ese valor. Desde entonces, cada push a `main` despliega la API.

## Pruebas (en este orden)

```bash
bash scripts/evidencias.sh          # fases 1 a 6
bash scripts/fase7-hpa.sh           # HPA con carga
bash scripts/fase8-actualizacion.sh # actualización, fallo y rollback
bash scripts/preguntas.sh           # preguntas 2 y 3
# fase 9: hacer un push a main y luego
bash scripts/logs.sh
```

Las salidas se guardan en `docs/evidencias/`.

## Seguridad

- La contraseña de la base de datos se genera en el clúster y no está en el repositorio.
- El pipeline entra a AWS con OIDC, sin llaves fijas.
- No se suben claves, `terraform.tfvars` ni archivos `.tfstate`.

## Destruir todo

```bash
bash scripts/down.sh
```

Borra primero el namespace (para que los controladores eliminen el ALB y el volumen EBS), luego ejecuta `terraform destroy` y verifica que no queden recursos. Después, borrar la variable `AWS_ROLE_ARN` en GitHub.