FROM python:3.12-slim
WORKDIR /app

ENV PYTHONUNBUFFERED=1

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY sync.py aws_secrets.py ./
RUN useradd --system --create-home app
USER app

CMD ["python", "sync.py"]
