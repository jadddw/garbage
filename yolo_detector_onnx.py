#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
YOLO Detector using ONNX Runtime - For Android compatibility
This module uses ONNX format instead of PyTorch
"""

import onnxruntime as ort
import numpy as np
import cv2
from PIL import Image

# YOLO class names (COCO dataset)
CLASS_NAMES = [
    'person', 'bicycle', 'car', 'motorcycle', 'airplane', 'bus', 'train', 'truck', 'boat',
    'traffic light', 'fire hydrant', 'stop sign', 'parking meter', 'bench', 'bird', 'cat', 'dog',
    'horse', 'sheep', 'cow', 'elephant', 'bear', 'zebra', 'giraffe', 'backpack', 'umbrella',
    'handbag', 'tie', 'suitcase', 'frisbee', 'skis', 'snowboard', 'sports ball', 'kite',
    'baseball bat', 'baseball glove', 'skateboard', 'surfboard', 'tennis racket', 'bottle',
    'wine glass', 'cup', 'fork', 'knife', 'spoon', 'bowl', 'banana', 'apple', 'sandwich',
    'orange', 'broccoli', 'carrot', 'hot dog', 'pizza', 'donut', 'cake', 'chair', 'couch',
    'potted plant', 'bed', 'dining table', 'toilet', 'tv', 'laptop', 'mouse', 'remote',
    'keyboard', 'cell phone', 'microwave', 'oven', 'toaster', 'sink', 'refrigerator', 'book',
    'clock', 'vase', 'scissors', 'teddy bear', 'hair drier', 'toothbrush'
]

# Global model instance
_onnx_session = None

def get_onnx_session(model_path='yolov8n.onnx'):
    """Get ONNX Runtime session (singleton pattern)"""
    global _onnx_session
    if _onnx_session is None:
        print(f"Loading ONNX model: {model_path}")
        _onnx_session = ort.InferenceSession(model_path)
        print("ONNX model loaded successfully!")
    return _onnx_session

def preprocess_image(image_path, input_size=320):
    """Preprocess image for YOLO ONNX model"""
    # Read image
    img = cv2.imread(image_path)
    if img is None:
        raise ValueError(f"Cannot read image: {image_path}")

    # Store original size
    orig_h, orig_w = img.shape[:2]

    # Resize to input size
    img_resized = cv2.resize(img, (input_size, input_size))

    # Convert BGR to RGB
    img_rgb = cv2.cvtColor(img_resized, cv2.COLOR_BGR2RGB)

    # Normalize to [0, 1] and transpose to CHW format
    img_normalized = img_rgb.astype(np.float32) / 255.0
    img_chw = np.transpose(img_normalized, (2, 0, 1))

    # Add batch dimension
    img_batch = np.expand_dims(img_chw, axis=0)

    return img_batch, img, orig_w, orig_h

def postprocess_detections(output, orig_w, orig_h, conf_threshold=0.25, iou_threshold=0.45):
    """Post-process YOLO ONNX output"""
    # YOLO v8 output format: [batch, 84, 2100]
    # 84 = 4 (bbox) + 80 (classes)
    # 2100 = number of anchors (for 320x320 input)

    predictions = output[0]  # Remove batch dimension
    predictions = np.transpose(predictions, (1, 0))  # [2100, 84]

    # Extract bbox and class scores
    boxes = predictions[:, :4]  # [x_center, y_center, width, height]
    scores = predictions[:, 4:]  # [80 classes]

    # Get max class score and class id for each detection
    class_ids = np.argmax(scores, axis=1)
    confidences = np.max(scores, axis=1)

    # Filter by confidence threshold
    mask = confidences > conf_threshold
    boxes = boxes[mask]
    confidences = confidences[mask]
    class_ids = class_ids[mask]

    # Convert from center format to corner format
    boxes_xyxy = np.zeros_like(boxes)
    boxes_xyxy[:, 0] = boxes[:, 0] - boxes[:, 2] / 2  # x1
    boxes_xyxy[:, 1] = boxes[:, 1] - boxes[:, 3] / 2  # y1
    boxes_xyxy[:, 2] = boxes[:, 0] + boxes[:, 2] / 2  # x2
    boxes_xyxy[:, 3] = boxes[:, 1] + boxes[:, 3] / 2  # y2

    # Scale boxes to original image size
    boxes_xyxy[:, [0, 2]] *= orig_w / 320
    boxes_xyxy[:, [1, 3]] *= orig_h / 320

    # Apply NMS
    indices = cv2.dnn.NMSBoxes(
        boxes_xyxy.tolist(),
        confidences.tolist(),
        conf_threshold,
        iou_threshold
    )

    detections = []
    if len(indices) > 0:
        for i in indices.flatten():
            detection = {
                'class': CLASS_NAMES[class_ids[i]],
                'confidence': float(confidences[i]),
                'bbox': boxes_xyxy[i].tolist()
            }
            detections.append(detection)

    return detections

def draw_detections(image, detections):
    """Draw bounding boxes on image"""
    for det in detections:
        x1, y1, x2, y2 = [int(v) for v in det['bbox']]
        label = f"{det['class']}: {det['confidence']:.2f}"

        # Draw rectangle
        cv2.rectangle(image, (x1, y1), (x2, y2), (0, 255, 0), 2)

        # Draw label background
        (label_w, label_h), _ = cv2.getTextSize(label, cv2.FONT_HERSHEY_SIMPLEX, 0.5, 1)
        cv2.rectangle(image, (x1, y1 - label_h - 10), (x1 + label_w, y1), (0, 255, 0), -1)

        # Draw label text
        cv2.putText(image, label, (x1, y1 - 5), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 0, 0), 1)

    return image

def detect_image_onnx(image_path, save_path, conf_threshold=0.25):
    """Detect objects in image using ONNX model"""
    # Get ONNX session
    session = get_onnx_session()

    # Preprocess
    input_data, orig_img, orig_w, orig_h = preprocess_image(image_path)

    # Run inference
    input_name = session.get_inputs()[0].name
    output = session.run(None, {input_name: input_data})

    # Postprocess
    detections = postprocess_detections(output[0], orig_w, orig_h, conf_threshold)

    # Draw detections
    result_img = draw_detections(orig_img.copy(), detections)

    # Save result
    cv2.imwrite(save_path, result_img)

    return detections

# For testing
if __name__ == "__main__":
    import os

    # Test the ONNX detector
    test_image = "test_image.jpg"  # Replace with your test image

    if os.path.exists(test_image):
        print("Testing ONNX detector...")
        detections = detect_image_onnx(test_image, "test_result_onnx.jpg")

        print(f"\nFound {len(detections)} objects:")
        for i, det in enumerate(detections, 1):
            print(f"{i}. {det['class']}: {det['confidence']*100:.2f}%")
    else:
        print(f"Test image not found: {test_image}")
