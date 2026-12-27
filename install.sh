#!/usr/bin/env bash
# Instala o APEX CLI (binario standalone) no macOS ou Linux.
#
# Uso:
#   curl -fsSL https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.sh | bash
#
# Variaveis:
#   APEX_VERSION       versao/tag (padrao: latest)
#   APEX_INSTALL_DIR   pasta de instalacao (padrao: ~/.local/bin)
set -euo pipefail

REPO="LckOFc/apex-cli-backend"
VERSION="${APEX_VERSION:-latest}"
INSTALL_DIR="${APEX_INSTALL_DIR:-$HOME/.local/bin}"

case "$(uname -s)" in
	Darwin) os="darwin" ;;
	Linux) os="linux" ;;
	*) echo "SO nao suportado: $(uname -s)" >&2; exit 1 ;;
esac

case "$(uname -m)" in
	arm64 | aarch64) arch="arm64" ;;
	x86_64 | amd64) arch="x64" ;;
	*) echo "arquitetura nao suportada: $(uname -m)" >&2; exit 1 ;;
esac

asset="apex-${os}-${arch}"
if [ "$VERSION" = "latest" ]; then
	base="https://github.com/${REPO}/releases/latest/download"
else
	base="https://github.com/${REPO}/releases/download/${VERSION}"
fi

tmp="$(mktemp -d)"
staged=""
cleanup() {
	rm -rf "$tmp"
	if [ -n "$staged" ]; then rm -f "$staged"; fi
}
trap cleanup EXIT

echo "Baixando ${asset} (${VERSION})..."
curl -fL --proto '=https' --tlsv1.2 --retry 3 --progress-bar "${base}/${asset}" -o "${tmp}/${asset}"
curl -fsSL --proto '=https' --tlsv1.2 "${base}/SHA256SUMS" -o "${tmp}/SHA256SUMS"

# Aceita `<hash>  <asset>` e o formato binario `<hash> *<asset>`; exige hash de 64 hex.
expected="$(awk -v a="$asset" '{n=$2; sub(/^\*/,"",n); if (n == a) {h=tolower($1); if (h ~ /^[0-9a-f]{64}$/) {print h; exit}}}' "${tmp}/SHA256SUMS")"
if [ -z "$expected" ]; then
	echo "SHA256SUMS nao contem ${asset} (ou hash invalido)" >&2
	exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
	actual="$(sha256sum "${tmp}/${asset}" | awk '{print $1}')"
else
	actual="$(shasum -a 256 "${tmp}/${asset}" | awk '{print $1}')"
fi
if [ "$expected" != "$actual" ]; then
	echo "SHA256 nao confere para ${asset}" >&2
	echo "esperado: $expected" >&2
	echo "obtido:   $actual" >&2
	exit 1
fi

mkdir -p "$INSTALL_DIR"
target="${INSTALL_DIR}/apex"
# Instala em staging no mesmo diretorio, guarda o binario anterior uma vez e troca por mv (atomico).
staged="${INSTALL_DIR}/.apex.new.$$"
install -m 0755 "${tmp}/${asset}" "$staged"
if [ -f "$target" ] && [ ! -f "${target}.bak" ]; then
	cp -p "$target" "${target}.bak"
fi
mv -f "$staged" "$target"
staged=""
if [ "$os" = "darwin" ]; then
	xattr -d com.apple.quarantine "$target" 2>/dev/null || true
fi
reported="$("$target" --version 2>/dev/null || true)"
case "$reported" in
	[0-9]*.[0-9]*) ;;
	*)
		echo "binario instalado nao respondeu --version; restaurando backup" >&2
		if [ -f "${target}.bak" ]; then mv -f "${target}.bak" "$target"; else rm -f "$target"; fi
		exit 1
		;;
esac

echo
echo "Instalado em ${INSTALL_DIR}/apex"
case ":${PATH}:" in
	*":${INSTALL_DIR}:"*) ;;
	*)
		echo
		echo "Adicione ao PATH (uma vez):"
		echo "  echo 'export PATH=\"${INSTALL_DIR}:\$PATH\"' >> ~/.zshrc   # ou ~/.bashrc"
		echo "Depois abra um terminal novo, ou rode:"
		echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
		;;
esac
echo
case ":${PATH}:" in
	*":${INSTALL_DIR}:"*) echo "Abra a CLI com: apex" ;;
	*) echo "Abra agora com: ${INSTALL_DIR}/apex (ou adicione ao PATH e use: apex)" ;;
esac
