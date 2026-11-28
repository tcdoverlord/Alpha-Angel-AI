FROM python:3.13-slim
WORKDIR /app
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
COPY angel_platform ./angel_platform
COPY api ./api
COPY assets ./assets
COPY migrations ./migrations
COPY run_angel.py validate_backup.py ./
EXPOSE 8765
CMD ["python", "run_angel.py", "--host", "0.0.0.0", "--no-browser"]
