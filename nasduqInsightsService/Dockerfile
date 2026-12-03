FROM python:3.12-slim
WORKDIR /app

ENV MPLBACKEND=Agg \
    MPLCONFIGDIR=/tmp/matplotlib \
    PYTHONUNBUFFERED=1

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY insights.py .

RUN useradd --system --create-home app
USER app

EXPOSE 8000
CMD ["uvicorn", "insights:app", "--host", "0.0.0.0", "--port", "8000"]
