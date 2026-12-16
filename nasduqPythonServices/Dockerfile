FROM python:3.12-slim
WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY uk_data_retrieval.py .
COPY sync_us_catalog.py .
COPY aws_secrets.py .

RUN useradd --system --create-home app
USER app

EXPOSE 8000
CMD ["uvicorn", "uk_data_retrieval:app", "--host", "0.0.0.0", "--port", "8000"]
