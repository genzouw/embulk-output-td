FROM eclipse-temurin:8-jre-noble

LABEL maintainer "genzouw <genzouw@gmail.com>"

# curl のバージョンはベースイメージ更新で変わるため固定しない
# hadolint ignore=DL3008
RUN apt-get update \
  && apt-get upgrade -y \
  && apt-get -y install \
    --no-install-recommends \
    curl \
  && apt-get clean \
  && rm -rf /var/cache/apt/archives/* /var/lib/apt/lists/*

ENV HOME /root

# Embulk 0.10 系は Ruby 製プラグイン (embulk-output-td) を読み込むときに、
# 本体の jar と同じ版の embulk gem と msgpack gem を要求する。
# msgpack gem は embulk gem の依存として一緒に入る。
# 本体と gem の版がずれないよう、版はこの ARG だけで指定する。
# 版を変えるときは、直下の SHA256 も配布元の jar の値に合わせて更新する。
# Renovate は版だけを書き換えるため、SHA256 を更新するまでビルドは失敗する。
ARG EMBULK_VERSION=0.10.50
ARG EMBULK_SHA256=e72eb8c0f7fc4302481d0be1c28d963fe1473996afed984fbd95a805aa0a700c
ARG JRUBY_VERSION=9.4.16.1
ARG JRUBY_SHA256=962db7081068bef521b2220980cbda45767fd249a6309aa89165f5b4c158e3ba
ARG EMBULK_OUTPUT_TD_VERSION=0.8.3

# 取得した jar は、実行する前にハッシュを照合する。
# 配布元が一時的に 429 や 5xx を返してもビルドを失敗させないよう、取得は再試行する。
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
RUN curl -fsSL --retry 5 \
  --create-dirs -o $HOME/.embulk/bin/embulk "https://github.com/embulk/embulk/releases/download/v${EMBULK_VERSION}/embulk-${EMBULK_VERSION}.jar" \
  && echo "${EMBULK_SHA256}  $HOME/.embulk/bin/embulk" | sha256sum -c - \
  && chmod +x $HOME/.embulk/bin/embulk \
  && curl -fsSL --retry 5 \
    --create-dirs -o $HOME/.embulk/lib/jruby-complete.jar \
    "https://repo1.maven.org/maven2/org/jruby/jruby-complete/${JRUBY_VERSION}/jruby-complete-${JRUBY_VERSION}.jar" \
  && echo "${JRUBY_SHA256}  $HOME/.embulk/lib/jruby-complete.jar" | sha256sum -c - \
  && echo "jruby=file://$HOME/.embulk/lib/jruby-complete.jar" > $HOME/.embulk/embulk.properties \
  && $HOME/.embulk/bin/embulk gem install embulk -v "${EMBULK_VERSION}" \
  && $HOME/.embulk/bin/embulk gem install embulk-output-td -v "${EMBULK_OUTPUT_TD_VERSION}"

COPY ./docker-entrypoint.sh /
ENTRYPOINT ["/docker-entrypoint.sh"]
