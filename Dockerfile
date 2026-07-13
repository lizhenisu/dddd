# syntax=docker/dockerfile:1.7

FROM ubuntu:24.04

ARG PYTHON_VERSION=3.14
ARG UV_VERSION=0.10.11
ARG TORCH_VERSION=2.11.0
ARG TORCH_INDEX_URL=https://download.pytorch.org/whl/cu130
ARG NVM_VERSION=v0.40.4
ARG CODEX_VERSION=latest

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_INSTALL_DIR=/opt/python \
    NVM_DIR=/root/.nvm \
    CUDA_DEVICE_ORDER=PCI_BUS_ID \
    PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True \
    TORCH_NCCL_ASYNC_ERROR_HANDLING=1 \
    NCCL_DEBUG=WARN \
    TOKENIZERS_PARALLELISM=false \
    PYTHONPATH=/workspace/atomllm/src \
    PATH=/opt/venv/bin:/opt/node-bin:/root/.local/bin:${PATH}

RUN apt-get update \
    && apt-get install --yes --no-install-recommends \
        bash-completion build-essential ca-certificates cmake curl dnsutils \
        fd-find file git git-lfs gh htop iproute2 iputils-ping jq less \
        libgomp1 lsof nano netcat-openbsd ninja-build openssh-client \
        openssh-server patch pkg-config procps ripgrep rsync shellcheck \
        sqlite3 strace tmux tree unzip vim-tiny wget zip \
    && rm -rf /var/lib/apt/lists/* \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && git lfs install --system \
    && git config --system --add safe.directory /workspace/atomllm \
    && curl -LsSf "https://astral.sh/uv/${UV_VERSION}/install.sh" | sh \
    && uv python install "${PYTHON_VERSION}" \
    && uv venv --python "${PYTHON_VERSION}" /opt/venv

RUN mkdir -p "${NVM_DIR}" \
    && curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" \
        | PROFILE=/root/.bashrc bash \
    && . "${NVM_DIR}/nvm.sh" \
    && nvm install --lts \
    && nvm alias default 'lts/*' \
    && nvm use default \
    && npm install --global "@openai/codex@${CODEX_VERSION}" \
    && ln -sfn "$(dirname "$(nvm which default)")" /opt/node-bin \
    && node --version \
    && npm --version \
    && codex --version

RUN <<'BASHRC'
cat >> /root/.bashrc <<'EOF'

export GIT_SSH_KEY_PATH="$HOME/ssh-key-main/id_ed25519"
export GIT_SSH_COMMAND="ssh -i $GIT_SSH_KEY_PATH -o StrictHostKeyChecking=no"

export HTTP_PROXY="http://172.31.179.72:7897"
export HTTPS_PROXY="http://172.31.179.72:7897"
export ALL_PROXY="http://172.31.179.72:7897"
export NO_PROXY="localhost,127.0.0.1,::1,*.local,*.lan,*.internal,10.*"
EOF
BASHRC

CMD ["/bin/bash"]
