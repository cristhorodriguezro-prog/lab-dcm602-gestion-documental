#!/bin/bash
API=http://localhost:8000
jsonval() { python3 -c "import sys,json; print(json.load(sys.stdin)$1)"; }
echo "=== 1. CREAR ==="
RESP=$(curl -s -X POST $API/documentos -H 'Content-Type: application/json' \
  -d '{"nombre":"contrato-marco-2026","tipo":"pdf"}'); echo "$RESP"
FOLIO=$(echo "$RESP" | jsonval '["folio"]')
echo; echo "=== 2. SUBIR ==="
echo "Contenido de prueba" > /tmp/doc.txt
curl -s -X POST $API/documentos/$FOLIO/contenido -F "archivo=@/tmp/doc.txt"
echo; echo; echo "=== 3. LISTAR UNO (tras Lambda) ==="; sleep 8
curl -s $API/documentos/$FOLIO
echo; echo; echo "=== 4. LISTAR TODOS ==="; curl -s $API/documentos
echo; echo; echo "=== 5. EDITAR ==="
curl -s -X PUT $API/documentos/$FOLIO -H 'Content-Type: application/json' \
  -d '{"estado":"APROBADO"}'
echo; echo; echo "=== 6. BORRAR ==="; curl -s -X DELETE $API/documentos/$FOLIO
echo; echo "--- verificacion ---"; curl -s $API/documentos/$FOLIO; echo
