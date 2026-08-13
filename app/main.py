import os
import uuid
from datetime import datetime, timezone
from typing import Optional

import boto3
from fastapi import FastAPI, File, HTTPException, UploadFile
from pydantic import BaseModel

BUCKET = os.environ["BUCKET"]
TABLA = os.environ["TABLE"]

s3 = boto3.client("s3")
tabla = boto3.resource("dynamodb").Table(TABLA)

app = FastAPI(title="API de gestion documental", version="1.0")


class DocumentoNuevo(BaseModel):
    nombre: str
    tipo: str


class DocumentoEdicion(BaseModel):
    nombre: Optional[str] = None
    tipo: Optional[str] = None
    estado: Optional[str] = None


def ahora():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def buscar(folio):
    item = tabla.get_item(Key={"folio": folio}).get("Item")
    if not item:
        raise HTTPException(status_code=404, detail="No existe el folio " + folio)
    return item


@app.get("/salud")
def salud():
    return {"estado": "ok", "bucket": BUCKET, "tabla": TABLA}


@app.post("/documentos", status_code=201)
def crear(doc: DocumentoNuevo):
    folio = "DOC-" + uuid.uuid4().hex[:8].upper()
    item = {
        "folio": folio,
        "nombre": doc.nombre,
        "tipo": doc.tipo,
        "estado": "REGISTRADO",
        "fecha_creacion": ahora(),
    }
    tabla.put_item(Item=item, ConditionExpression="attribute_not_exists(folio)")
    return item


@app.post("/documentos/{folio}/contenido")
def subir(folio: str, archivo: UploadFile = File(...)):
    buscar(folio)
    clave = "documentos/" + folio + "/" + archivo.filename
    s3.upload_fileobj(archivo.file, BUCKET, clave)
    resp = tabla.update_item(
        Key={"folio": folio},
        UpdateExpression=(
            "SET s3_key = :k, estado = :e, "
            "fecha_carga = :f, nombre_archivo = :n"
        ),
        ExpressionAttributeValues={
            ":k": clave,
            ":e": "ALMACENADO",
            ":f": ahora(),
            ":n": archivo.filename,
        },
        ReturnValues="ALL_NEW",
    )
    return resp["Attributes"]


@app.get("/documentos/{folio}")
def detalle(folio: str):
    return buscar(folio)


@app.get("/documentos")
def inventario():
    items = tabla.scan().get("Items", [])
    return {"total": len(items), "documentos": items}


@app.put("/documentos/{folio}")
def editar(folio: str, cambios: DocumentoEdicion):
    buscar(folio)
    campos = {k: v for k, v in cambios.dict().items() if v is not None}
    if not campos:
        raise HTTPException(status_code=400, detail="No se enviaron campos")
    partes = [k + " = :" + k for k in campos]
    valores = {":" + k: v for k, v in campos.items()}
    partes.append("fecha_modificacion = :fm")
    valores[":fm"] = ahora()
    resp = tabla.update_item(
        Key={"folio": folio},
        UpdateExpression="SET " + ", ".join(partes),
        ExpressionAttributeValues=valores,
        ReturnValues="ALL_NEW",
    )
    return resp["Attributes"]


@app.delete("/documentos/{folio}")
def borrar(folio: str):
    item = buscar(folio)
    clave = item.get("s3_key")
    if clave:
        s3.delete_object(Bucket=BUCKET, Key=clave)
    tabla.delete_item(Key={"folio": folio})
    return {"folio": folio, "eliminado": True, "objeto_s3": clave}
