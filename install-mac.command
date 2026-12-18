#!/bin/bash
# UNIA MOD para Traktor Pro 4.5.x en macOS - instalador
# Doble clic en este archivo (o: bash install-mac.command) y elegir una opcion.
#
# Opciones por linea de comandos (sin menu):
#   --copia       instala en una copia "Traktor Pro 4 UNIA.app" (recomendado)
#   --original    instala directamente en "Traktor Pro 4.app"
#   --restaurar   vuelve a poner el qml original de NI donde se haya instalado el mod
#   --reparar     si macOS dice que "Traktor Pro 4 UNIA" esta danada: quita cuarentena y la vuelve a firmar (solo la copia)

set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
MOD_QML="$DIR/qml"
# En el repo los archivos estan en Resources/qml; en el paquete de release, en qml/
[ -d "$MOD_QML" ] || MOD_QML="$DIR/Resources/qml"
APPS_DIR="${APPS_DIR:-/Applications}"
BACKUP_ROOT="${BACKUP_ROOT:-$HOME/Documents/Native Instruments/UNIA-MOD-backup}"
COPY_NAME="Traktor Pro 4 UNIA.app"
# Este archivo solo existe en el mod, no en el qml original de NI
MOD_MARKER="Screens/Shared/Variables/Version.qml"

say()  { printf '%s\n' "$*"; }
ok()   { printf '\033[32m%s\033[0m\n' "$*"; }
err()  { printf '\033[31m%s\033[0m\n' "$*" >&2; }
fin()  { say ""; say "Listo. Podes cerrar esta ventana."; exit "${1:-0}"; }

find_original_app() {
  local c
  for c in "$APPS_DIR/Native Instruments/Traktor Pro 4/Traktor Pro 4.app" \
           "$APPS_DIR/Native Instruments/Traktor Pro 4.app" \
           "$APPS_DIR/Traktor Pro 4.app"; do
    if [ -d "$c" ]; then printf '%s\n' "$c"; return 0; fi
  done
  find "$APPS_DIR" -maxdepth 4 -type d -name "Traktor Pro 4.app" 2>/dev/null | head -n 1
}

app_version() {
  local plist="$1/Contents/Info.plist" v=""
  if [ -x /usr/libexec/PlistBuddy ]; then
    v="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist" 2>/dev/null)"
  fi
  if [ -z "$v" ] && [ -f "$plist" ]; then
    v="$(grep -A1 'CFBundleShortVersionString' "$plist" | sed -n 's:.*<string>\(.*\)</string>.*:\1:p' | head -n 1)"
  fi
  [ -z "$v" ] && v="desconocida"
  printf '%s\n' "$v"
}

# Usa sudo solo si hace falta para escribir en la carpeta
sudo_for() {
  if [ -w "$1" ]; then printf ''; else printf 'sudo'; fi
}

traktor_running() {
  command -v pgrep >/dev/null 2>&1 || return 1
  pgrep -f "Traktor Pro 4.app/Contents/MacOS" >/dev/null 2>&1
}

copy_tree() {  # copy_tree ORIGEN DESTINO  (copia el contenido de ORIGEN dentro de DESTINO, combinando)
  local S; S="$(sudo_for "$2")"
  $S cp -R "$1/." "$2/" || return 1
  $S find "$2" \( -name '._*' -o -name '.DS_Store' \) -delete 2>/dev/null
  return 0
}

app_management_help() {
  err "macOS no dejo modificar la app."
  say "Abri Ajustes del Sistema > Privacidad y seguridad > Gestion de apps (App Management)"
  say "y activa \"Terminal\". Despues cerra esta ventana y volve a ejecutar el instalador."
}

ensure_backup() {  # ensure_backup APP_ORIGINAL
  local qml="$1/Contents/Resources/qml" ver dest
  ver="$(app_version "$1")"
  dest="$BACKUP_ROOT/qml-$ver"
  if [ -d "$dest" ]; then
    say "Copia de seguridad del qml original ya existe: $dest"
    BACKUP_DIR="$dest"; return 0
  fi
  if [ -f "$qml/$MOD_MARKER" ]; then
    err "El qml de \"$1\" ya tiene un mod instalado y no hay copia de seguridad del original."
    say "Si tenes el qml original de Traktor $ver (por ejemplo en el disco donde vino este instalador),"
    say "copialo a: $dest  y volve a ejecutar."
    return 1
  fi
  mkdir -p "$BACKUP_ROOT" || return 1
  say "Guardando copia de seguridad del qml original en: $dest"
  cp -R "$qml" "$dest" || return 1
  BACKUP_DIR="$dest"
}

install_into() {  # install_into APP
  local qml="$1/Contents/Resources/qml"
  if [ ! -d "$qml" ]; then err "No encuentro $qml"; return 1; fi
  say "Copiando UNIA MOD en: $qml"
  if ! copy_tree "$MOD_QML" "$qml"; then app_management_help; return 1; fi
  if [ ! -f "$qml/$MOD_MARKER" ]; then err "La copia no se completo."; return 1; fi
  if grep -q 'MasterTempo.coarse"; enabled: !shift' "$qml/CSI/S5/Mixer.qml" 2>/dev/null; then
    ok "S5 master tempo: de a 1 BPM (con Shift, fino)."
  else
    err "Aviso: CSI/S5/Mixer.qml no tiene el cambio del master tempo (1 BPM)."
  fi
  ok "UNIA MOD instalado en \"$1\"."
}

do_install() {  # do_install copia|original
  local orig target ver S
  orig="$(find_original_app)"
  if [ -z "$orig" ]; then err "No encuentro Traktor Pro 4.app en $APPS_DIR."; return 1; fi
  ver="$(app_version "$orig")"
  say "Traktor encontrado: $orig (version $ver)"
  case "$ver" in 4.5*|4.6*) ;; *) say "Aviso: este paquete fue preparado y revisado para Traktor 4.5.x y 4.6.x.";; esac

  ensure_backup "$orig" || return 1

  if [ "$1" = "copia" ]; then
    target="$(dirname "$orig")/$COPY_NAME"
    if [ -d "$target" ]; then
      local cver; cver="$(app_version "$target")"
      if [ "$cver" != "$ver" ]; then
        # La copia es de otra version de Traktor (p. ej. 4.5.1 y el original ya es 4.6.0):
        # se guarda con la version en el nombre y se crea una copia nueva del original.
        local old; old="$(dirname "$orig")/${COPY_NAME%.app} $cver.app"
        say "La copia existente es Traktor $cver; el original es $ver."
        say "La guardo como: $old"
        S="$(sudo_for "$(dirname "$orig")")"
        if [ -e "$old" ]; then err "Ya existe $old. Movela o borrala y volve a ejecutar."; return 1; fi
        $S mv "$target" "$old" || { app_management_help; return 1; }
      else
        say "Uso la copia existente: $target"
      fi
    fi
    if [ ! -d "$target" ]; then
      say "Creando la copia \"$COPY_NAME\" (puede tardar un poco)..."
      S="$(sudo_for "$(dirname "$orig")")"
      if command -v ditto >/dev/null 2>&1; then
        $S ditto "$orig" "$target" || { app_management_help; return 1; }
      else
        $S cp -R "$orig" "$target" || { app_management_help; return 1; }
      fi
    fi
  else
    target="$orig"
  fi

  install_into "$target" || return 1
  say ""
  say "Abri Traktor desde: $target"
  say "Si macOS dice que la app esta danada o no se puede abrir, ejecuta este instalador"
  say "otra vez y elegi la opcion \"Reparar\"."
}

do_restore() {
  local orig app qml any=0 S
  orig="$(find_original_app)"
  if [ -z "$orig" ]; then err "No encuentro Traktor Pro 4.app en $APPS_DIR."; return 1; fi
  BACKUP_DIR="$BACKUP_ROOT/qml-$(app_version "$orig")"
  if [ ! -d "$BACKUP_DIR" ]; then
    err "No hay copia de seguridad en $BACKUP_DIR"
    say "Podes copiar ahi el qml original de Traktor y volver a ejecutar."
    return 1
  fi
  for app in "$orig" "$(dirname "$orig")/$COPY_NAME"; do
    qml="$app/Contents/Resources/qml"
    if [ -f "$qml/$MOD_MARKER" ]; then
      any=1
      say "Restaurando qml original en: $app"
      S="$(sudo_for "$app/Contents/Resources")"
      if ! { $S rm -rf "$qml" && $S cp -R "$BACKUP_DIR" "$qml"; }; then app_management_help; return 1; fi
      ok "Restaurado."
    fi
  done
  [ "$any" = 1 ] || say "No encontre el mod instalado en ninguna app. Nada que restaurar."
  say "(Para borrar la copia, simplemente tira \"$COPY_NAME\" a la papelera.)"
}

do_repair() {
  local orig target
  orig="$(find_original_app)"
  target="$(dirname "$orig")/$COPY_NAME"
  if [ ! -d "$target" ]; then err "No existe la copia \"$COPY_NAME\". Esta opcion solo repara la copia."; return 1; fi
  say "Quitando cuarentena y volviendo a firmar (firma local) \"$COPY_NAME\"..."
  say "Te puede pedir la contrasena de tu usuario de la Mac."
  sudo xattr -cr "$target" || return 1
  sudo codesign --force --deep --sign - --preserve-metadata=entitlements "$target" || return 1
  ok "Listo. Proba abrir \"$COPY_NAME\" de nuevo (si pregunta, permiti acceso al microfono/audio)."
}

# ---------------------------------------------------------------------------

if [ ! -f "$MOD_QML/$MOD_MARKER" ]; then
  err "No encuentro los archivos del mod en: $MOD_QML"
  say "Este instalador tiene que estar junto a la carpeta \"qml\" del mod."
  fin 1
fi

if traktor_running; then
  err "Traktor esta abierto. Cerralo y volve a ejecutar el instalador."
  fin 1
fi

ACTION="${1:-}"
if [ -z "$ACTION" ]; then
  say "=============================================="
  say " UNIA MOD para Traktor Pro 4.5 - instalador Mac"
  say "=============================================="
  say " 1) Instalar en una COPIA \"Traktor Pro 4 UNIA\" (recomendado)"
  say " 2) Instalar en el Traktor original"
  say " 3) Restaurar el qml original"
  say " 4) Reparar la copia si macOS dice que esta danada"
  say " 5) Salir"
  printf 'Opcion [1-5]: '
  read -r choice
  case "$choice" in
    1) ACTION="--copia" ;;
    2) ACTION="--original" ;;
    3) ACTION="--restaurar" ;;
    4) ACTION="--reparar" ;;
    *) fin 0 ;;
  esac
fi

case "$ACTION" in
  --copia)     do_install copia;    rc=$? ;;
  --original)  do_install original; rc=$? ;;
  --restaurar) do_restore;          rc=$? ;;
  --reparar)   do_repair;           rc=$? ;;
  -h|--help)   sed -n '2,11p' "$0"; rc=0 ;;
  *)           err "Opcion desconocida: $ACTION"; rc=1 ;;
esac
fin "$rc"
