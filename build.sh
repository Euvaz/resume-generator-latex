#!/bin/bash

set -euo pipefail

SOURCE_DIR="${PWD}"

if [[ -t 0 ]]; then
  echo "[ERROR] Provide the age private key on standard input." >&2
  exit 1
fi
SOPS_AGE_KEY="$(cat)"
export SOPS_AGE_KEY

# Decrypted files stay in memory and never reach the mounted repository.
BUILD_DIR="$(mktemp --directory -p /dev/shm)"
trap 'rm -rf -- "${BUILD_DIR}"' EXIT

ln -s "${SOURCE_DIR}/def" "${SOURCE_DIR}/doc" "${SOURCE_DIR}/pre" "${BUILD_DIR}/"
ln -s /opt/fonts "${BUILD_DIR}/fonts"
cd -- "${BUILD_DIR}"

bash -eo pipefail "${SOURCE_DIR}/gen.sh"

for merge in ./out/merge/*.tex; do
  name="$(basename -- "${merge}" .tex)"
  echo "[INFO] COMPILING: ${name}.pdf" >&2
  # The second pass resolves the hyperref references.
  for _ in 1 2; do
    if ! xelatex -interaction=nonstopmode -halt-on-error \
      -output-directory ./out/pdf/ "${merge}" > "./out/${name}.txt"; then
      grep -A 3 "^!" "./out/${name}.txt" >&2 || tail -n 20 "./out/${name}.txt" >&2
      exit 1
    fi
  done
done

mkdir -p "${SOURCE_DIR}/out/pdf"
cp -- ./out/pdf/*.pdf "${SOURCE_DIR}/out/pdf/"
