import hashlib
import os
import urllib.parse
from datetime import datetime, timezone

import boto3

s3 = boto3.client("s3")
tabla = boto3.resource("dynamodb").Table(os.environ["TABLE"])


def lambda_handler(event, context):
    procesados = []
    for registro in event["Records"]:
        bucket = registro["s3"]["bucket"]["name"]
        clave = urllib.parse.unquote_plus(registro["s3"]["object"]["key"])
        folio = clave.split("/")[1]

        objeto = s3.get_object(Bucket=bucket, Key=clave)
        cuerpo = objeto["Body"].read()

        tabla.update_item(
            Key={"folio": folio},
            UpdateExpression=(
                "SET tamano_bytes = :t, hash_sha256 = :h, "
                "content_type = :c, fecha_verificacion = :f"
            ),
            ExpressionAttributeValues={
                ":t": len(cuerpo),
                ":h": hashlib.sha256(cuerpo).hexdigest(),
                ":c": objeto.get("ContentType", "desconocido"),
                ":f": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            },
        )
        procesados.append(folio)
    return {"procesados": procesados}
