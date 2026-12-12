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
ARG EMBULK_VERSION=0.10.50

RUN curl -fsSL \
  --create-dirs -o $HOME/.embulk/bin/embulk "https://github.com/embulk/embulk/releases/download/v${EMBULK_VERSION}/embulk-${EMBULK_VERSION}.jar" \
  && chmod +x $HOME/.embulk/bin/embulk \
  && curl -fsSL \
    --create-dirs -o $HOME/.embulk/lib/jruby-complete-9.4.3.0.jar \
    "https://repo1.maven.org/maven2/org/jruby/jruby-complete/9.4.3.0/jruby-complete-9.4.3.0.jar" \
  && echo "jruby=file://$HOME/.embulk/lib/jruby-complete-9.4.3.0.jar" > $HOME/.embulk/embulk.properties \
  && $HOME/.embulk/bin/embulk gem install embulk -v "${EMBULK_VERSION}" \
  && $HOME/.embulk/bin/embulk gem install embulk-output-td

COPY ./docker-entrypoint.sh /
ENTRYPOINT ["/docker-entrypoint.sh"]
