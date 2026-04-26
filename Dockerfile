FROM python:3.12-slim-bookworm
# FROM arm64v8/python:3.12-slim-bookworm   ← descomenta si usas Mac M1/M2

WORKDIR /app

# ── Sistema base (igual al del profesor) ────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    make \
    zip \
    unzip \
    curl \
    vim \
    nano \
    virtualenv \
    iputils-ping \
    git \
    less \
    ssh \
    && rm -rf /var/lib/apt/lists/*

# ── AWS CLI (igual al del profesor) ─────────────────────────────────────────
RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && \
    unzip awscliv2.zip && \
    ./aws/install && \
    rm -rf awscliv2.zip aws/

ENV AWS_CLI_PATH=/usr/local/aws-cli/current/bin
ENV PATH="$AWS_CLI_PATH:${PATH}"

RUN aws --version

# ── Terraform (igual al del profesor, por si lo necesitas) ───────────────────
ARG TF_VERSION=1.11.3
RUN curl -LO "https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip" && \
    unzip "terraform_${TF_VERSION}_linux_amd64.zip" && \
    mv terraform /usr/local/bin/ && \
    rm "terraform_${TF_VERSION}_linux_amd64.zip"

RUN terraform --version

# ── OpenTofu (pedido por el profesor para el proyecto) ───────────────────────
ARG TOFU_VERSION=1.9.1
RUN curl -LO "https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/tofu_${TOFU_VERSION}_linux_amd64.zip" && \
    unzip "tofu_${TOFU_VERSION}_linux_amd64.zip" && \
    mv tofu /usr/local/bin/ && \
    rm "tofu_${TOFU_VERSION}_linux_amd64.zip"

RUN tofu --version

# ── Python: dependencias del profesor + las del proyecto ────────────────────
COPY requirements.txt .
RUN pip3 install -r requirements.txt

RUN pip3 install --upgrade virtualenv

# ── Limpieza final ───────────────────────────────────────────────────────────
RUN apt-get purge -y --auto-remove && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

CMD ["/bin/bash"]
