from flask import Flask, request, render_template, jsonify, send_from_directory
import os
from werkzeug.utils import secure_filename
import uuid
import json
from datetime import datetime
from yolo_detector import get_yolo_model, detect_image  # 图片检测模块
from video_detector import detect_video, get_video_info  # 视频检测模块

app = Flask(__name__)

# 配置上传文件夹
UPLOAD_FOLDER = 'uploads'
RESULT_FOLDER = 'results'  # YOLO推理结果保存文件夹
HISTORY_FILE = 'history.json'  # 历史记录文件
ALLOWED_IMAGE_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'bmp'}
ALLOWED_VIDEO_EXTENSIONS = {'mp4', 'avi', 'mov', 'mkv', 'flv', 'wmv'}
ALLOWED_EXTENSIONS = ALLOWED_IMAGE_EXTENSIONS | ALLOWED_VIDEO_EXTENSIONS

# 如果上传文件夹不存在，创建它
if not os.path.exists(UPLOAD_FOLDER):
    os.makedirs(UPLOAD_FOLDER)

# 如果结果文件夹不存在，创建它
if not os.path.exists(RESULT_FOLDER):
    os.makedirs(RESULT_FOLDER)

app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER
app.config['RESULT_FOLDER'] = RESULT_FOLDER
app.config['HISTORY_FILE'] = HISTORY_FILE
app.config['MAX_CONTENT_LENGTH'] = 500 * 1024 * 1024  # 限制最大500MB（支持视频）

# 加载YOLO模型（使用yolo_detector.py模块）
# 自动检测模型路径（兼容Windows和Linux）
MODEL_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "yolov8n.pt")
model = get_yolo_model(MODEL_PATH)  # 在启动时加载模型

def allowed_file(filename):
    """检查文件扩展名是否允许"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

def is_image_file(filename):
    """判断是否为图片文件"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_IMAGE_EXTENSIONS

def is_video_file(filename):
    """判断是否为视频文件"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_VIDEO_EXTENSIONS

def load_history():
    """加载历史记录"""
    if os.path.exists(app.config['HISTORY_FILE']):
        try:
            with open(app.config['HISTORY_FILE'], 'r', encoding='utf-8') as f:
                return json.load(f)
        except:
            return []
    return []

def save_history(history):
    """保存历史记录"""
    with open(app.config['HISTORY_FILE'], 'w', encoding='utf-8') as f:
        json.dump(history, f, ensure_ascii=False, indent=2)

def add_to_history(record):
    """添加一条历史记录"""
    history = load_history()
    history.insert(0, record)  # 最新的记录放在最前面

    # 只保留最近100条记录
    if len(history) > 100:
        history = history[:100]

    save_history(history)

def run_yolo_inference(image_path):
    """
    对图片进行YOLO推理（使用yolo_detector.py模块）

    Args:
        image_path: 输入图片路径

    Returns:
        result_image_path: 推理后的标注图片路径
        detections: 检测结果列表
    """
    # 生成唯一的结果文件名
    result_filename = f"{uuid.uuid4()}.jpg"
    result_path = os.path.join(app.config['RESULT_FOLDER'], result_filename)

    # 调用yolo_detector.py模块进行检测
    detections = detect_image(image_path, save_path=result_path, conf_threshold=0.25)

    return result_path, detections

def run_yolo_video_inference(video_path):
    """
    对视频进行YOLO推理（使用video_detector.py模块）

    Args:
        video_path: 输入视频路径

    Returns:
        result_video_path: 推理后的标注视频路径
        stats: 统计信息字典
    """
    # 生成唯一的结果文件名
    result_filename = f"{uuid.uuid4()}.mp4"
    result_path = os.path.join(app.config['RESULT_FOLDER'], result_filename)

    # 调用video_detector.py模块进行检测
    stats = detect_video(video_path, save_path=result_path, conf_threshold=0.25)

    return result_path, stats

@app.route('/')
def index():
    """渲染主页"""
    return render_template('index.html')

@app.route('/upload', methods=['POST'])
def upload_file():
    """处理文件上传并进行YOLO推理（支持图片和视频）"""
    # 检查请求中是否有文件
    if 'file' not in request.files:
        return jsonify({'success': False, 'message': '没有文件被上传'}), 400

    file = request.files['file']

    # 检查文件名是否为空
    if file.filename == '':
        return jsonify({'success': False, 'message': '没有选择文件'}), 400

    # 检查文件类型是否允许
    if file and allowed_file(file.filename):
        # 保存原始文件
        filename = secure_filename(file.filename)
        # 使用UUID生成唯一文件名，避免冲突
        unique_filename = f"{uuid.uuid4()}_{filename}"
        filepath = os.path.join(app.config['UPLOAD_FOLDER'], unique_filename)
        file.save(filepath)

        try:
            # 判断是图片还是视频
            if is_image_file(filename):
                # 处理图片
                result_path, detections = run_yolo_inference(filepath)
                result_filename = os.path.basename(result_path)

                # 创建历史记录
                history_record = {
                    'id': str(uuid.uuid4()),
                    'type': 'image',
                    'timestamp': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
                    'original_filename': filename,
                    'original_filepath': filepath,
                    'result_file': f'/results/{result_filename}',
                    'detections': detections,
                    'detection_count': len(detections)
                }

                # 添加到历史记录
                add_to_history(history_record)

                return jsonify({
                    'success': True,
                    'type': 'image',
                    'message': f'图片上传成功！检测到 {len(detections)} 个物体',
                    'original_filename': filename,
                    'result_file': f'/results/{result_filename}',
                    'detections': detections,
                    'record_id': history_record['id']
                }), 200

            elif is_video_file(filename):
                # 处理视频
                result_path, stats = run_yolo_video_inference(filepath)
                result_filename = os.path.basename(result_path)

                # 创建历史记录
                history_record = {
                    'id': str(uuid.uuid4()),
                    'type': 'video',
                    'timestamp': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
                    'original_filename': filename,
                    'original_filepath': filepath,
                    'result_file': f'/results/{result_filename}',
                    'video_stats': stats,
                    'detections_summary': stats['detections_summary'],
                    'total_frames': stats['total_frames'],
                    'fps': stats['fps'],
                    'duration': stats['duration']
                }

                # 添加到历史记录
                add_to_history(history_record)

                return jsonify({
                    'success': True,
                    'type': 'video',
                    'message': f'视频上传成功！共处理 {stats["processed_frames"]} 帧',
                    'original_filename': filename,
                    'result_file': f'/results/{result_filename}',
                    'video_stats': stats,
                    'record_id': history_record['id']
                }), 200

            else:
                return jsonify({
                    'success': False,
                    'message': '不支持的文件类型'
                }), 400

        except Exception as e:
            import traceback
            error_detail = traceback.format_exc()
            print(f"处理失败: {error_detail}")
            return jsonify({
                'success': False,
                'message': f'处理失败: {str(e)}'
            }), 500
    else:
        return jsonify({
            'success': False,
            'message': '不支持的文件类型，请上传图片或视频文件'
        }), 400

@app.route('/results/<filename>')
def get_result_image(filename):
    """返回YOLO推理结果图片"""
    return send_from_directory(app.config['RESULT_FOLDER'], filename)

@app.route('/history', methods=['GET'])
def get_history():
    """获取历史记录"""
    try:
        history = load_history()
        return jsonify({
            'success': True,
            'history': history,
            'count': len(history)
        }), 200
    except Exception as e:
        return jsonify({
            'success': False,
            'message': f'获取历史记录失败: {str(e)}'
        }), 500

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)
