FROM python:3.12-slim
RUN pip install --no-cache-dir "opencv-python-headless>=4.10" numpy onnxruntime
WORKDIR /app
COPY face_server.py face_detection_yunet_2023mar.onnx face_recognition_sface_2021dec.onnx nsfw_*.onnx /app/
CMD ["python", "-u", "/app/face_server.py"]
