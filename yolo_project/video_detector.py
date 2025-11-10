"""
视频YOLO检测模块
支持 mp4, avi, mov 等常见视频格式
"""

import os
import cv2
from yolo_detector import get_yolo_model


def detect_video(video_path, save_path, conf_threshold=0.25, progress_callback=None,
                 process_every_n_frames=3, max_resolution=1280, model_path=None):
    """
    对视频进行YOLO检测（优化版：跳帧+自动降分辨率）

    Args:
        video_path: 输入视频路径
        save_path: 结果视频保存路径
        conf_threshold: 置信度阈值
        progress_callback: 进度回调函数 callback(current_frame, total_frames, detections)
        process_every_n_frames: 每N帧处理一次（默认3，速度提升3倍）
        max_resolution: 最大分辨率限制（默认1280，超过会自动缩放）
        model_path: 模型文件路径（可选）

    Returns:
        dict: 包含统计信息的字典
        {
            'total_frames': 总帧数,
            'fps': 视频帧率,
            'duration': 视频时长（秒）,
            'detections_summary': 检测统计,
            'optimization_info': 优化信息
        }
    """
    # 获取 YOLO 模型（支持动态切换）
    model = get_yolo_model(model_path)

    # 打开视频
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        raise Exception(f"无法打开视频文件: {video_path}")

    # 获取视频信息
    fps = int(cap.get(cv2.CAP_PROP_FPS))
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    orig_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    orig_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    duration = total_frames / fps if fps > 0 else 0

    # 自动降分辨率优化
    scale_factor = 1.0
    width, height = orig_width, orig_height

    if max(orig_width, orig_height) > max_resolution:
        scale_factor = max_resolution / max(orig_width, orig_height)
        width = int(orig_width * scale_factor)
        height = int(orig_height * scale_factor)
        print(f"⚡ 优化：分辨率从 {orig_width}x{orig_height} 缩放到 {width}x{height}")
        print(f"   预计速度提升: {(1/scale_factor**2):.1f}倍")

    print(f"视频信息: {width}x{height}, {fps}fps, {total_frames}帧, {duration:.2f}秒")
    print(f"⚡ 优化：每{process_every_n_frames}帧处理一次，速度提升约{process_every_n_frames}倍")

    # 创建视频写入器（确保MP4格式能被浏览器播放）
    # 使用mp4v编码，这是OpenCV最稳定的选择
    fourcc = cv2.VideoWriter_fourcc(*'mp4v')
    out = cv2.VideoWriter(save_path, fourcc, fps, (width, height))

    if not out.isOpened():
        cap.release()
        print("⚠️ mp4v编码失败，尝试使用XVID编码")
        fourcc = cv2.VideoWriter_fourcc(*'XVID')
        # 如果mp4失败，生成avi文件
        save_path_avi = save_path.replace('.mp4', '.avi')
        out = cv2.VideoWriter(save_path_avi, fourcc, fps, (width, height))
        if out.isOpened():
            save_path = save_path_avi
            print(f"✅ 改用AVI格式: {save_path_avi}")

    if not out.isOpened():
        cap.release()
        raise Exception(f"无法创建输出视频文件，尝试的编码都失败了")

    # 统计信息
    detections_summary = {}
    current_frame = 0
    processed_frames = 0
    last_annotated_frame = None  # 缓存上一个检测帧

    print("开始处理视频...")

    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break

            current_frame += 1

            # 如果需要缩放
            if scale_factor != 1.0:
                frame = cv2.resize(frame, (width, height))

            # 跳帧优化：只在指定帧上运行YOLO
            if current_frame % process_every_n_frames == 1:
                # YOLO 推理
                results = model.predict(
                    source=frame,
                    conf=conf_threshold,
                    save=False,
                    verbose=False  # 减少输出
                )

                processed_frames += 1

                # 提取检测信息并绘制
                frame_detections = []
                if len(results) > 0:
                    result = results[0]

                    # 统计检测到的类别
                    for box in result.boxes:
                        class_name = result.names[int(box.cls[0])]
                        confidence = float(box.conf[0])

                        frame_detections.append({
                            'class': class_name,
                            'confidence': confidence
                        })

                        # 更新总体统计
                        if class_name not in detections_summary:
                            detections_summary[class_name] = 0
                        detections_summary[class_name] += 1

                    # 获取标注后的帧
                    last_annotated_frame = result.plot()
                else:
                    last_annotated_frame = frame

                # 进度回调
                if progress_callback:
                    progress_callback(current_frame, total_frames, frame_detections)

                # 写入输出视频
                out.write(last_annotated_frame)
            else:
                # 跳过的帧使用上一个检测结果或原始帧
                if last_annotated_frame is not None:
                    out.write(last_annotated_frame)
                else:
                    out.write(frame)

            # 打印进度
            if current_frame % 30 == 0:  # 每30帧打印一次
                progress = (current_frame / total_frames) * 100
                print(f"进度: {current_frame}/{total_frames} ({progress:.1f}%) | 已处理YOLO帧: {processed_frames}")

        print(f"✅ 视频处理完成！")
        print(f"   总帧数: {current_frame}")
        print(f"   YOLO处理帧数: {processed_frames}")
        print(f"   跳过帧数: {current_frame - processed_frames}")
        print(f"   速度提升: 约{current_frame / max(processed_frames, 1):.1f}倍")

    finally:
        # 释放资源
        cap.release()
        out.release()

    # 返回统计信息
    return {
        'total_frames': total_frames,
        'processed_frames': processed_frames,
        'fps': fps,
        'duration': duration,
        'width': width,
        'height': height,
        'detections_summary': detections_summary,
        'optimization_info': {
            'skip_frames': process_every_n_frames,
            'resolution_scaled': scale_factor != 1.0,
            'original_resolution': f"{orig_width}x{orig_height}",
            'output_resolution': f"{width}x{height}",
            'speed_boost': f"{process_every_n_frames * (1/scale_factor**2):.1f}x"
        }
    }


def get_video_info(video_path):
    """
    获取视频基本信息（不进行检测）

    Args:
        video_path: 视频路径

    Returns:
        dict: 视频信息
    """
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        raise Exception(f"无法打开视频文件: {video_path}")

    info = {
        'fps': int(cap.get(cv2.CAP_PROP_FPS)),
        'total_frames': int(cap.get(cv2.CAP_PROP_FRAME_COUNT)),
        'width': int(cap.get(cv2.CAP_PROP_FRAME_WIDTH)),
        'height': int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT)),
    }

    info['duration'] = info['total_frames'] / info['fps'] if info['fps'] > 0 else 0

    cap.release()

    return info
