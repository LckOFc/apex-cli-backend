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
trap 'rm -rf "$tmp"' EXIT

echo "Baixando ${asset} (${VERSION})..."
curl -fL --retry 3 --progress-bar "${base}/${asset}" -o "${tmp}/${asset}"
curl -fsSL "${base}/SHA256SUMS" -o "${tmp}/SHA256SUMS"

expected="$(awk -v a="$asset" '$2 == a {print $1}' "${tmp}/SHA256SUMS")"
if [ -z "$expected" ]; then
	echo "SHA256SUMS nao contem ${asset}" >&2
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
install -m 0755 "${tmp}/${asset}" "${INSTALL_DIR}/apex"
if [ "$os" = "darwin" ]; then
	xattr -d com.apple.quarantine "${INSTALL_DIR}/apex" 2>/dev/null || true
fi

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
