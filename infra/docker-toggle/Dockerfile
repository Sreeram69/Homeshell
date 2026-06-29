FROM python:3.11-alpine
WORKDIR /app
RUN apk add --no-cache docker-cli && pip install --no-cache-dir flask docker gunicorn
COPY app /app
EXPOSE 8000
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "main:app"]
