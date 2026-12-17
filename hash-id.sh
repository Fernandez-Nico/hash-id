#!/usr/bin/env bash
set -euo pipefail

QUIET=0
INPUT_HASH=""

show_help() {
  cat <<'EOF'
Uso: ./hash-id.sh [opciones] [hash]

Identifica algoritmos o formatos candidatos probables a partir de la longitud
y el patrón de caracteres de una cadena (100% en local, sin conexión).

Opciones:
  -q, --quiet     Muestra solo los candidatos detectados
  -h, --help      Muestra esta ayuda

Ejemplos:
  ./hash-id.sh 5d41402abc4b2a76b9719d911017c592
  ./hash-id.sh -q e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
  ./hash-id.sh
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -q|--quiet)
      QUIET=1
      shift
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    -*)
      echo "Error: opción desconocida '$1'" >&2
      show_help
      exit 1
      ;;
    *)
      if [ -n "$INPUT_HASH" ]; then
        echo "Error: indica un solo valor a analizar." >&2
        exit 1
      fi
      INPUT_HASH="$1"
      shift
      ;;
  esac
done

for cmd in awk tr printf; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: se requiere '$cmd' disponible en el sistema." >&2
    exit 1
  fi
done

if [ -z "$INPUT_HASH" ]; then
  printf "Introduce el hash o cadena a identificar: " >&2
  IFS= read -r INPUT_HASH
fi

# Limpiamos retornos de carro y espacios/saltos accidentales al copiar y pegar
CLEAN_HASH="$(printf '%s' "$INPUT_HASH" | tr -d '\r\n' | awk '{gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print}')"

if [ -z "$CLEAN_HASH" ]; then
  echo "Error: la entrada está vacía." >&2
  exit 1
fi

LEN="${#CLEAN_HASH}"
CANDIDATES=()
ENCODING="Desconocido"

# 1. Formatos modulares con prefijo '$' (crypt, bcrypt, argon2, etc.)
if [[ "$CLEAN_HASH" =~ ^\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{53}$ ]]; then
  ENCODING="Modular (bcrypt)"
  CANDIDATES+=("bcrypt")
elif [[ "$CLEAN_HASH" =~ ^\$argon2(i|d|id)\$ ]]; then
  ENCODING="Modular (Argon2)"
  CANDIDATES+=("Argon2i / Argon2d / Argon2id")
elif [[ "$CLEAN_HASH" =~ ^\$6\$ ]]; then
  ENCODING="Modular (SHA-512 crypt)"
  CANDIDATES+=("SHA-512 crypt (Unix /etc/shadow)")
elif [[ "$CLEAN_HASH" =~ ^\$5\$ ]]; then
  ENCODING="Modular (SHA-256 crypt)"
  CANDIDATES+=("SHA-256 crypt (Unix /etc/shadow)")
elif [[ "$CLEAN_HASH" =~ ^\$1\$ ]]; then
  ENCODING="Modular (MD5 crypt)"
  CANDIDATES+=("MD5 crypt (Unix)")
fi

# 2. Cadenas hexadecimales (0-9, a-f / A-F)
if [ "${#CANDIDATES[@]}" -eq 0 ] && [[ "$CLEAN_HASH" =~ ^[0-9a-fA-F]+$ ]]; then
  if [[ "$CLEAN_HASH" =~ ^[0-9a-f]+$ ]]; then
    ENCODING="Hexadecimal (minúsculas)"
  elif [[ "$CLEAN_HASH" =~ ^[0-9A-F]+$ ]]; then
    ENCODING="Hexadecimal (mayúsculas)"
  else
    ENCODING="Hexadecimal (mayúsculas y minúsculas)"
  fi

  case "$LEN" in
    32)
      CANDIDATES+=("MD5" "NTLM" "MD4")
      ;;
    40)
      CANDIDATES+=("SHA-1" "RIPEMD-160")
      ;;
    56)
      CANDIDATES+=("SHA-224" "SHA3-224")
      ;;
    64)
      CANDIDATES+=("SHA-256" "SHA3-256" "BLAKE2s-256")
      ;;
    96)
      CANDIDATES+=("SHA-384" "SHA3-384")
      ;;
    128)
      CANDIDATES+=("SHA-512" "SHA3-512" "BLAKE2b-512" "Whirlpool")
      ;;
    *)
      CANDIDATES+=("Hexadecimal de $LEN caracteres (algoritmo personalizado o no estándar)")
      ;;
  esac
fi

# 3. Posible Base64 / Base64url si no encajó antes
if [ "${#CANDIDATES[@]}" -eq 0 ] && [[ "$CLEAN_HASH" =~ ^[A-Za-z0-9+/=_-]+$ ]] && [ "$LEN" -ge 4 ]; then
  if [[ "$CLEAN_HASH" =~ ^[A-Za-z0-9+/]+={0,2}$ ]] && [ $((LEN % 4)) -eq 0 ]; then
    ENCODING="Base64 (posible codificación, no un hash puro)"
    CANDIDATES+=("Base64 (puede contener un hash codificado)")
  elif [[ "$CLEAN_HASH" =~ ^[A-Za-z0-9_-]+$ ]]; then
    ENCODING="Alfanumérico / Base64url"
    CANDIDATES+=("Base64url / Token o identificador codificado")
  fi
fi

# 4. Posible Base32 (alfabeto RFC 4648)
if [ "${#CANDIDATES[@]}" -eq 0 ] && [[ "$CLEAN_HASH" =~ ^[A-Z2-7]+=*$ ]] && [ "$LEN" -ge 8 ] && [ $((LEN % 8)) -eq 0 ]; then
  ENCODING="Base32"
  CANDIDATES+=("Base32 (posible clave OTP/TOTP o dato codificado)")
fi

if [ "${#CANDIDATES[@]}" -eq 0 ]; then
  if [ "$QUIET" -eq 0 ]; then
    printf "❓ No se ha podido inferir un formato conocido (longitud: %d caracteres).\n" "$LEN"
  fi
  exit 1
fi

if [ "$QUIET" -eq 1 ]; then
  printf "%s\n" "${CANDIDATES[@]}"
else
  printf "Longitud : %d caracteres\n" "$LEN"
  printf "Formato  : %s\n" "$ENCODING"
  printf "Candidatos probables:\n"
  for c in "${CANDIDATES[@]}"; do
    printf "  • %s\n" "$c"
  done
  printf "\nNota: la longitud y el formato indican candidatos probables, no certeza absoluta.\n"
fi
exit 0