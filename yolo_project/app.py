from flask import Flask, request, render_template, jsonify, send_from_directory
from flask_cors import CORS
from flask import make_response
from functools import wraps
import os
from werkzeug.utils import secure_filename
import uuid
import json
from datetime import datetime
from yolo_detector import get_yolo_model, detect_image  # 使用独立的YOLO模块

app = Flask(__name__)
CORS(app)  # 启用CORS，允许Android APP访问

# 启用响应压缩
from flask_compress import Compress
Compress(app)

# 配置上传文件夹
UPLOAD_FOLDER = 'uploads'
RESULT_FOLDER = 'results'  # YOLO推理结果保存文件夹
HISTORY_FILE = 'history.json'  # 历史记录文件
ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'bmp', 'mp4', 'avi', 'mov', 'mkv', 'flv', 'wmv'}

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
# 定义可用的模型列表和路径
AVAILABLE_MODELS = {
    'yolov8n.pt': {
        'path': os.path.join(os.path.dirname(os.path.abspath(__file__)), "yolov8n.pt"),
        'compatible': True,
        'description': '官方标准模型'
    },
    'v88.pt': {
        'path': r'C:\Users\ddw27\Desktop\v88.pt',
        'compatible': True,  # 使用兼容层加载
        'description': '自定义模型（使用兼容模式）'
    },
    '11.pt': {
        'path': r'C:\Users\ddw27\Desktop\11.pt',
        'compatible': True,  # 使用兼容层加载
        'description': '自定义模型（使用兼容模式）'
    },
    'best.pt': {
        'path': r'C:\Users\ddw27\Desktop\best.pt',
        'compatible': True,  # 使用兼容层加载
        'description': '最佳训练模型（使用兼容模式）'
    }
}

# 默认模型
DEFAULT_MODEL = 'yolov8n.pt'
model = get_yolo_model(AVAILABLE_MODELS[DEFAULT_MODEL]['path'])  # 在启动时加载默认模型

def allowed_file(filename):
    """检查文件扩展名是否允许"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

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

def run_yolo_inference(image_path, model_path=None):
    """
    对图片进行YOLO推理（使用yolo_detector.py模块）

    Args:
        image_path: 输入图片路径
        model_path: 模型文件路径（可选，默认使用全局模型）

    Returns:
        result_image_path: 推理后的标注图片路径
        detections: 检测结果列表
    """
    # 生成唯一的结果文件名
    result_filename = f"{uuid.uuid4()}.jpg"
    result_path = os.path.join(app.config['RESULT_FOLDER'], result_filename)

    # 调用yolo_detector.py模块进行检测
    detections = detect_image(image_path, save_path=result_path, conf_threshold=0.25, model_path=model_path)

    return result_path, detections

@app.route('/')
def index():
    """渲染主页"""
    return render_template('index.html')

@app.route('/upload', methods=['POST'])
def upload_file():
    """处理文件上传并进行YOLO推理"""
    # 检查请求中是否有文件
    if 'file' not in request.files:
        return jsonify({'success': False, 'message': '没有文件被上传'}), 400

    file = request.files['file']

    # 获取选择的模型（如果有）
    selected_model = request.form.get('model', DEFAULT_MODEL)

    # 验证模型是否在可用列表中
    if selected_model not in AVAILABLE_MODELS:
        selected_model = DEFAULT_MODEL

    model_info = AVAILABLE_MODELS[selected_model]

    # 检查模型是否兼容
    if not model_info['compatible']:
        return jsonify({
            'success': False,
            'message': f'⚠️ 模型 {selected_model} 不兼容当前ultralytics版本\n\n' +
                      f'原因: 此模型需要旧版本的ultralytics和Addmodules模块\n\n' +
                      f'建议: 使用 yolov8n.pt 或用最新版本重新训练模型'
        }), 400

    model_path = model_info['path']

    # 验证模型文件是否存在
    if not os.path.exists(model_path):
        return jsonify({
            'success': False,
            'message': f'模型文件不存在: {selected_model}'
        }), 400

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
            ext = os.path.splitext(filename)[1].lower()
            is_video = ext in ['.mp4', '.avi', '.mov', '.mkv', '.flv', '.wmv']

            if is_video:
                # 视频检测
                from video_detector import detect_video
                from video_converter import convert_to_h264, is_ffmpeg_available

                # 使用.mp4格式（浏览器原生支持）
                result_filename = f"{uuid.uuid4()}.mp4"
                result_path = os.path.join(app.config['RESULT_FOLDER'], result_filename)

                stats = detect_video(filepath, result_path, conf_threshold=0.25, model_path=model_path)

                # 尝试用ffmpeg转码成H.264（提高兼容性）
                if is_ffmpeg_available() and result_path.endswith('.mp4'):
                    temp_path = result_path.replace('.mp4', '_temp.mp4')
                    os.rename(result_path, temp_path)

                    if convert_to_h264(temp_path, result_path):
                        # 转码成功，删除临时文件
                        os.remove(temp_path)
                        print("✅ 视频已转码为H.264，浏览器兼容性更好")
                    else:
                        # 转码失败，使用原文件
                        os.rename(temp_path, result_path)
                        print("⚠️ 使用OpenCV生成的原始视频")

                # 创建历史记录
                history_record = {
                    'id': str(uuid.uuid4()),
                    'timestamp': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
                    'original_filename': filename,
                    'type': 'video',
                    'result_file': f'/results/{result_filename}',
                    'video_stats': stats,
                    'total_frames': stats.get('total_frames', 0),
                    'detections_summary': stats.get('detections_summary', {})
                }

                add_to_history(history_record)

                return jsonify({
                    'success': True,
                    'type': 'video',
                    'message': f'视频处理成功！共处理 {stats.get("total_frames", 0)} 帧',
                    'result_file': f'/results/{result_filename}',
                    'video_stats': stats
                }), 200

            else:
                # 图片检测（原有逻辑）
                result_image_path, detections = run_yolo_inference(filepath, model_path=model_path)

                # 获取结果图片的相对路径（用于前端访问）
                result_filename = os.path.basename(result_image_path)

                # 创建历史记录
                history_record = {
                    'id': str(uuid.uuid4()),
                    'timestamp': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
                    'original_filename': filename,
                    'type': 'image',
                    'result_file': f'/results/{result_filename}',
                    'detections': detections,
                    'detection_count': len(detections)
                }

                # 添加到历史记录
                add_to_history(history_record)

                return jsonify({
                    'success': True,
                    'type': 'image',
                    'message': f'文件上传成功！检测到 {len(detections)} 个物体',
                    'result_file': f'/results/{result_filename}',
                    'detections': detections
                }), 200

        except Exception as e:
            import traceback
            traceback.print_exc()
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
    """返回YOLO推理结果图片/视频（带缓存优化）"""
    response = make_response(send_from_directory(app.config['RESULT_FOLDER'], filename))

    # 设置缓存头，提升加载速度
    response.headers['Cache-Control'] = 'public, max-age=3600'  # 缓存1小时

    return response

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
