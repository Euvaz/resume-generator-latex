FROM docker.io/mikefarah/yq:4.55.1@sha256:fa87b3ad7c976c0bed64906caf15d7038da29b47d70259a613aa7694de6dc71b AS yq

FROM ghcr.io/getsops/sops:v3.13.3-alpine@sha256:ae501277bf742f1662e0f881f43dd8fd6798b489a8058e921dbf6cda597140ea AS sops

FROM docker.io/library/alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e AS base

FROM base AS fonts

ARG JUNCTION_COMMIT=fb73260e86dd301b383cf6cc9ca8e726ef806535

ADD --checksum=sha256:250677c929d3775a30913643594379af264ac2ef2801035aa1dcbe30b9be23a6 \
  https://github.com/alerque/libertinus/releases/download/v7.051/Libertinus-7.051.tar.zst \
  /tmp/libertinus.tar.zst
ADD --checksum=sha256:ddd48df222a01c35c227d38643dcf39df8eec96a3f08828424ca02e1c7f6923f \
  https://raw.githubusercontent.com/theleagueof/junction/${JUNCTION_COMMIT}/Junction-regular.otf \
  /fonts/junction/
ADD --checksum=sha256:c12eb45e8764a687b53da149eeb9813d67762315fc3b42de13b1a7a6e2240150 \
  https://raw.githubusercontent.com/theleagueof/junction/${JUNCTION_COMMIT}/Junction-bold.otf \
  /fonts/junction/
ADD --checksum=sha256:e83ce69f9c3a634b81d595251bb47069cb78a524582bde4a0257736ee8d6a4d4 \
  https://raw.githubusercontent.com/theleagueof/junction/${JUNCTION_COMMIT}/Junction-light.otf \
  /fonts/junction/

# Alpine deletes superseded packages, so exact pins break rebuilds.
# hadolint ignore=DL3018
RUN apk add --no-cache zstd \
  && mkdir -p /fonts/Libertinus /tmp/libertinus \
  && zstd -d /tmp/libertinus.tar.zst -o /tmp/libertinus.tar \
  && tar -xf /tmp/libertinus.tar -C /tmp/libertinus --strip-components=1 \
  && cp /tmp/libertinus/static/OTF/LibertinusSerif-Regular.otf \
    /tmp/libertinus/static/OTF/LibertinusSerif-Bold.otf \
    /tmp/libertinus/static/OTF/LibertinusSerif-Italic.otf \
    /tmp/libertinus/static/OTF/LibertinusSerif-BoldItalic.otf \
    /fonts/Libertinus/ \
  && chmod -R a+rX /fonts

FROM base AS texlive

# The tlnet-final snapshot is frozen, unlike the rolling CTAN mirrors.
ARG TEXLIVE_REPOSITORY=ftp.math.utah.edu/pub/tex/historic/systems/texlive/2025/tlnet-final

ADD --checksum=sha256:311df9f1477fd90c520159d1feddc2d6270f010d8349d1f6bdb9461a93b48a5c \
  https://${TEXLIVE_REPOSITORY}/install-tl-unx.tar.gz /tmp/install-tl.tar.gz

ENV PATH=/opt/texlive/bin/x86_64-linuxmusl:$PATH

# Alpine deletes superseded packages, so exact pins break rebuilds.
# hadolint ignore=DL3018
RUN apk add --no-cache fontconfig gnupg perl wget xz \
  && mkdir /tmp/install-tl \
  && tar -xzf /tmp/install-tl.tar.gz -C /tmp/install-tl --strip-components=1 \
  && printf '%s\n' \
    'selected_scheme scheme-infraonly' \
    'TEXDIR /opt/texlive' \
    'TEXMFLOCAL /opt/texlive/texmf-local' \
    'TEXMFSYSCONFIG /opt/texlive/texmf-config' \
    'TEXMFSYSVAR /opt/texlive/texmf-var' \
    'tlpdbopt_autobackup 0' \
    'tlpdbopt_install_docfiles 0' \
    'tlpdbopt_install_srcfiles 0' \
    > /tmp/texlive.profile \
  && /tmp/install-tl/install-tl \
    --profile=/tmp/texlive.profile \
    --repository="https://${TEXLIVE_REPOSITORY}" \
  && tlmgr install \
    amsfonts \
    enumitem \
    etoolbox \
    fontspec \
    geometry \
    hyperref \
    latex-bin \
    titlesec \
    tools \
    url \
    xcolor \
    xetex \
  && find /opt/texlive/bin/x86_64-linuxmusl -mindepth 1 \
    ! -name kpsewhich ! -name xdvipdfmx ! -name xelatex ! -name xetex -delete \
  && find /opt/texlive/texmf-var/web2c -mindepth 1 -maxdepth 1 ! -name xetex -exec rm -rf {} + \
  && rm -rf /opt/texlive/install-tl* \
    /opt/texlive/texmf-dist/fonts/afm \
    /opt/texlive/texmf-dist/fonts/type1/public/lm \
    /opt/texlive/texmf-dist/tex/luatex \
    /opt/texlive/tlpkg

FROM base

# Alpine deletes superseded packages, so exact pins break rebuilds.
# hadolint ignore=DL3018
RUN apk add --no-cache bash fontconfig

COPY --from=yq /usr/bin/yq /usr/local/bin/yq
COPY --from=sops /usr/local/bin/sops /usr/local/bin/sops
COPY --from=fonts /fonts /opt/fonts
COPY --from=texlive /opt/texlive /opt/texlive
COPY --chmod=755 build.sh /usr/local/bin/build-resume

ENV PATH=/opt/texlive/bin/x86_64-linuxmusl:$PATH

WORKDIR /src
ENTRYPOINT ["build-resume"]
