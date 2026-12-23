#!/usr/bin/env sh
# Valida cada configuración de Terraform sin tocar AWS ni el estado remoto, con un directorio de datos temporal.
set -eu
for dir in bootstrap stack; do
  echo "=== terraform validate: $dir"
  TF_DATA_DIR="$(mktemp -d)"
  if command -v cygpath >/dev/null 2>&1; then TF_DATA_DIR="$(cygpath -m "$TF_DATA_DIR")"; fi
  export TF_DATA_DIR
  terraform -chdir="$dir" init -backend=false -input=false >/dev/null
  terraform -chdir="$dir" validate
  rm -rf "$TF_DATA_DIR"
done
