FROM nvcr.io/nvidia/pytorch:26.10-py3
RUN pip install --no-cache-dir "transformers>=4.46" av
WORKDIR /app
COPY stt_server.py /app/
CMD ["python", "-u", "/app/stt_server.py"]
