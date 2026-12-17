<div align="center">

# hash-id

**Identificador rápido de hashes y formatos en línea de comandos (Bash)**

Analiza la longitud, el alfabeto y el prefijo de una cadena en local para sugerir algoritmos o codificaciones candidatas sin enviar datos a ningún servidor.

![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Platform](https://img.shields.io/badge/OS-Linux%20%7C%20Git%20Bash-0078D6?style=flat-square)
![Offline](https://img.shields.io/badge/Execution-100%25%20Local-009688?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-181717?style=flat-square)

</div>

---

## ¿Qué hace `hash-id`?

Cuando revisas logs, verificas descargas o inspeccionas cadenas en auditorías y análisis forense básico, es habitual encontrarte con un valor sin contexto y querer saber qué tipo de hash o formato podría ser.

* **Análisis 100% local:** no realiza peticiones de red ni envía el hash a terceros.
* **Limpieza automática:** elimina retornos de carro (`\r`), saltos de línea y espacios sobrantes al copiar y pegar.
* **Detección por formato y longitud:** distingue formatos modulares con `$` (`bcrypt`, `Argon2`, `SHA-512 crypt`, `SHA-256 crypt`, `MD5 crypt`), cadenas hexadecimales, `Base64`/`Base64url` y `Base32`.
* **Modo silencioso (`-q`):** imprime únicamente los candidatos detectados para encadenar con otras herramientas.
* **Códigos de salida claros:** devuelve `0` si encuentra candidatos y `1` si la entrada está vacía o no reconoce el patrón.

> **Nota técnica:** identificar un hash por su longitud o estructura ofrece **candidatos probables, no certeza absoluta**, ya que distintos algoritmos pueden compartir la misma longitud de salida (por ejemplo, `MD5`, `NTLM` y `MD4` tienen 32 caracteres hexadecimales).

---

## Tabla de referencia rápida

| Longitud / Patrón | Formato inferido | Candidatos habituales |
| :--- | :--- | :--- |
| `32` hex | Hexadecimal | `MD5`, `NTLM`, `MD4` |
| `40` hex | Hexadecimal | `SHA-1`, `RIPEMD-160` |
| `56` hex | Hexadecimal | `SHA-224`, `SHA3-224` |
| `64` hex | Hexadecimal | `SHA-256`, `SHA3-256`, `BLAKE2s-256` |
| `96` hex | Hexadecimal | `SHA-384`, `SHA3-384` |
| `128` hex | Hexadecimal | `SHA-512`, `SHA3-512`, `BLAKE2b-512`, `Whirlpool` |
| `$2a$` / `$2b$` / `$2y$` | Modular | `bcrypt` |
| `$argon2i$` / `$argon2d$` / `$argon2id$` | Modular | `Argon2i / Argon2d / Argon2id` |
| `$6$` / `$5$` / `$1$` | Modular | `SHA-512 crypt`, `SHA-256 crypt`, `MD5 crypt` |

---

## Instalación y uso

```bash
git clone https://github.com/Fernandez-Nico/hash-id.git
cd hash-id
chmod +x hash-id.sh
```
### Ejemplo de uso

```bash
# Pasar el hash como argumento
./hash-id.sh 5d41402abc4b2a76b9719d911017c592

# Modo interactivo (pide el valor al ejecutar)
./hash-id.sh

# Mostrar solo los candidatos (-q / --quiet)
./hash-id.sh -q e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855

# Ver ayuda
./hash-id.sh --help
```
