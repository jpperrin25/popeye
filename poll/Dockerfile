
FROM python:3.14-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY app.py wsgi.py ./
COPY templates/ ./templates/
COPY static/ ./static/

USER appuser

EXPOSE 80

CMD ["gunicorn", "--bind", "0.0.0.0:80", "--no-control-socket", "wsgi:app"]
