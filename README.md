# API de Gestion Documental en la Nube

Laboratorio integrador DCM 602, Diplomado en Cloud Engineering & Multicloud Architecture.
Region: us-east-2

## Arquitectura

El cliente accede por SSH al bastion en la subred publica. Desde ahi consume la API,
que corre en una instancia EC2 en subred privada sin IP publica. La API almacena los
binarios en S3 y los metadatos en DynamoDB, ambos alcanzados por VPC Gateway Endpoints,
sin pasar por internet. Al subir un objeto, S3 dispara una funcion Lambda que calcula
el hash y el tamano reales y enriquece el registro de metadatos de forma asincrona.

## Endpoints

| Operacion | Metodo | Ruta | Descripcion |
|---|---|---|---|
| Crear archivo | POST | /documentos | Genera folio y registra metadatos en DynamoDB |
| Subir archivo | POST | /documentos/{folio}/contenido | Sube el binario a S3 y vincula la clave al registro |
| Listar un archivo | GET | /documentos/{folio} | Devuelve los metadatos de un documento |
| Listar archivos | GET | /documentos | Devuelve el inventario completo |
| Editar archivo | PUT | /documentos/{folio} | Actualiza nombre, tipo o estado |
| Borrar archivo | DELETE | /documentos/{folio} | Elimina el registro y el objeto en S3 |
| Salud | GET | /salud | Verificacion de estado del servicio |

## Decisiones de diseno

**Base de datos: DynamoDB.** El acceso a los metadatos es siempre por folio, que es la
clave primaria. No existen consultas relacionales que justifiquen un motor SQL. Ademas
DynamoDB no cobra por hora, no exige subnet group ni instancia dedicada, y se alcanza
por gateway endpoint sin costo adicional.

**Donde corre la API: EC2 en subred privada.** La instancia no tiene IP publica. Su
Security Group solo acepta trafico desde el Security Group del bastion, no desde rangos
de IP. Las credenciales nunca aparecen en el codigo: boto3 las obtiene del rol IAM
adjunto a la instancia.

**Servicio nuevo: AWS Lambda.** Disparada por evento s3:ObjectCreated con filtro de
prefijo. Calcula tamano real y hash SHA-256 del objeto almacenado y los escribe en
DynamoDB. Resuelve un problema concreto: verificar la integridad del archivo sin
bloquear la respuesta HTTP al cliente.

## Seguridad

- Base de datos inalcanzable desde internet (DynamoDB solo por IAM y gateway endpoint)
- Cero credenciales en el codigo, todo por roles IAM
- SSH restringido a una unica IP, actualizada con abrir-ssh.sh
- Bucket con acceso publico bloqueado en los cuatro niveles
- Politicas IAM acotadas al ARN exacto de cada recurso
- La instancia privada no tiene salida a internet tras eliminar el NAT temporal

## Contenido del repositorio

- app/main.py: API FastAPI con las 6 operaciones
- lambda/lambda_function.py: funcion verificadora
- user-data.sh: aprovisionamiento de la instancia de la API
- abrir-ssh.sh: actualiza la regla SSH a la IP actual
- prueba.sh: recorrido de las 6 operaciones
- api-policy.json, lambda-policy.json: politicas de minimo privilegio
- limpieza.sh: eliminacion de todos los recursos
