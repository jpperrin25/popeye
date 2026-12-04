FROM python:3.14-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Creation d'un utilisateur non privilegie
RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

# Installation des dependances Python
COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Copie des fichiers applicatifs
COPY app.py wsgi.py ./
COPY templates/ ./templates/
COPY static/ ./static/

USER appuser

EXPOSE 80

# Un worker multithreade pour les requetes concurrentes.
# Configuration validee dans notre laboratoire Gunicorn.
# Desactivation du control socket pour l'utilisateur sans HOME cree.
CMD ["gunicorn", \
     "--bind", "0.0.0.0:80", \
     "--workers", "1", \
     "--worker-class", "gthread", \
     "--threads", "4", \
     "--no-control-socket", \
     "wsgi:app"]
