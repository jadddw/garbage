"""
Web应用的YOLO推理模块（适配层）
核心算法在 apictureee.py，这里只做Web应用需要的适配工作
修改算法请直接修改 apictureee.py
"""

import os
import cv2
import sys

# 导入 apictureee.py 中的 YOLO 模型加载逻辑
# 我们会直接使用 apictureee.py 里的模型
from ultralytics import YOLO

# 全局模型实例（和 apictureee.py 使用同样的方式）
_model_instance = None


def get_yolo_model(model_path=None):
    """
    获取YOLO模型实例（和 apictureee.py 里的逻辑一样）

    ⚠️ 如果要修改模型加载方式，请修改这里或 apictureee.py

    Args:
        model_path: 模型权重路径（默认自动查找当前目录下的yolov8n.pt）

    Returns:
        YOLO模型实例
    """
    # 如果没有指定路径，自动查找当前目录下的 yolov8n.pt
    if model_path is None:
        model_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "yolov8n.pt")
    global _model_instance
    if _model_instance is None:
        print(f"正在加载YOLO模型: {model_path}")
        _model_instance = YOLO(model_path)  # 和 apictureee.py 里一样的加载方式
        print("YOLO模型加载完成！")
    return _model_instance


def detect_image(image_path, save_path, conf_threshold=0.25):
    """
    对单张图片进行YOLO检测（Web应用专用）

    核心推理逻辑和 apictureee.py 里的 model.predict() 完全一样
    ⚠️ 如果要修改推理参数（如 conf, iou 等），请修改这里的 model.predict() 调用

    Args:
        image_path: 输入图片路径
        save_path: 结果图片保存路径
        conf_threshold: 置信度阈值（对应 apictureee.py 里的 conf_threshold）

    Returns:
        list: 检测结果列表，每项包含 class, confidence, bbox
    """
    # 使用和 apictureee.py 一样的模型
    model = get_yolo_model()

    # 执行推理（和 apictureee.py 里的 model.predict() 逻辑一样）
    results = model.predict(
        source=image_path,
        conf=conf_threshold,  # 置信度阈值
        save=False  # 不自动保存，我们手动控制
        # ⚠️ 如果 apictureee.py 里添加了其他参数，在这里也添加
    )

    # 以下是Web应用需要的额外处理（不在 apictureee.py 里）
    detections = []

    if len(results) > 0:
        result = results[0]

        # 提取检测信息（Web显示用）
        boxes = result.boxes
        for box in boxes:
            detection = {
                'class': result.names[int(box.cls[0])],
                'confidence': float(box.conf[0]),
                'bbox': box.xyxy[0].tolist()
            }
            detections.append(detection)

        # 保存标注后的图片（Web显示用）
        annotated_img = result.plot()
        cv2.imwrite(save_path, annotated_img)

    return detections

