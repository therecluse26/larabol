# Larabol in a box.
#
#   docker build -t larabol .
#   docker run --rm -p 8000:8000 larabol
#
# Then open http://127.0.0.1:8000. Ubuntu 26.04 LTS ships GnuCOBOL 3.2.
FROM ubuntu:26.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends gnucobol3 make gcc libc6-dev \
 && rm -rf /var/lib/apt/lists/*

# Ubuntu's cobc passes -D_FORTIFY_SOURCE twice (=2 and =3), and gcc
# warns about it for every file. These are the same flags, once.
ENV COB_CFLAGS="-std=c17 -finline-functions -pipe -Wno-unused -fsigned-char -D_FORTIFY_SOURCE=3"

WORKDIR /app
COPY . .

# Compile, create the database, and prove it works before it ships.
RUN [ -f .env ] || cp .env.example .env \
 && make -j"$(nproc)" \
 && ./artisan migrate:fresh --seed \
 && ./artisan test

EXPOSE 8000
CMD ["./artisan", "serve", "--host=0.0.0.0", "--port=8000"]
