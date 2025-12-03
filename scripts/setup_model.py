import os
import sys
import subprocess
import shutil
from pathlib import Path

def install(package):
    subprocess.check_call([sys.executable, "-m", "pip", "install", package])

def main():
    print("Checking dependencies...")
    try:
        import ultralytics
    except ImportError:
        print("Ultralytics not found. Installing...")
        try:
            install("ultralytics")
            import ultralytics
        except Exception as e:
            print(f"Failed to install ultralytics: {e}")
            print("Please install it manually: pip install ultralytics")
            return

    from ultralytics import YOLO

    # Define paths
    script_dir = Path(__file__).parent
    project_root = script_dir.parent
    models_dir = project_root / "assets" / "models"
    models_dir.mkdir(parents=True, exist_ok=True)
    
    model_name = "yolov8n-face-lindevs.pt"
    target_name = "yolov8n-face.tflite"
    target_path = models_dir / target_name

    if target_path.exists():
        print(f"Model already exists at {target_path}")
        return

    print("Downloading model...")
    # Download the model
    model_url = "https://github.com/lindevs/yolov8-face/releases/download/v1.0/yolov8n-face-lindevs.pt"
    
    try:
        # Use curl to download
        subprocess.check_call(["curl", "-L", "-o", model_name, model_url])
    except Exception as e:
        print(f"Failed to download model: {e}")
        return

    print("Exporting model to TFLite...")
    try:
        model = YOLO(model_name)
        # Export to TFLite (int8 quantization is recommended for mobile but requires data, using float16 or float32 for simplicity)
        # Note: flutter_vision often works best with float32 or float16. 
        # We will use standard export.
        model.export(format="tflite")
        
        # The export creates a file named 'yolov8n-face-lindevs.tflite' (usually)
        exported_file = Path("yolov8n-face-lindevs.tflite")
        
        if not exported_file.exists():
             # Sometimes it's in a subdirectory
             # Ultralytics 8.1+ might put it in current dir
             pass

        if exported_file.exists():
            shutil.move(str(exported_file), str(target_path))
            print(f"Success! Model placed at {target_path}")
            
            # Cleanup
            if os.path.exists(model_name):
                os.remove(model_name)
        else:
            print("Export failed: Output file not found.")
            
    except Exception as e:
        print(f"Export failed: {e}")

if __name__ == "__main__":
    main()
