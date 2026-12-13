ARG ELIXIR_IMAGE=hexpm/elixir:1.20.5-erlang-29.1.3-debian-trixie-20261123-slim
ARG RUNNER_IMAGE=debian:trixie-20261123-slim

FROM ${ELIXIR_IMAGE} AS builder

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
ENV MIX_ENV=prod

RUN mix local.hex --force && mix local.rebar --force

COPY mix.exs mix.lock ./
RUN mix deps.get --only prod --check-locked
RUN mkdir config
COPY config/config.exs config/prod.exs config/
RUN mix deps.compile

COPY priv priv
COPY lib lib
COPY assets assets
RUN mix compile
RUN mix assets.deploy

COPY config/runtime.exs config/
COPY rel rel
RUN mix release

FROM ${RUNNER_IMAGE} AS runner

RUN apt-get update \
  && apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 locales ca-certificates ffmpeg \
  && rm -rf /var/lib/apt/lists/* \
  && sed -i '/en_GB.UTF-8/s/^# //g' /etc/locale.gen \
  && locale-gen

ENV LANG=en_GB.UTF-8 LANGUAGE=en_GB:en LC_ALL=en_GB.UTF-8
ENV MIX_ENV=prod PHX_SERVER=true

WORKDIR /app
RUN useradd --system --home /app opensbc && mkdir -p /data && chown opensbc /app /data

COPY --from=builder --chown=opensbc /app/_build/prod/rel/open_sbc ./

USER opensbc

CMD ["/app/bin/open_sbc", "start"]
