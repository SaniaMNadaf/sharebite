from flask import Flask, request, jsonify
from flask_cors import CORS

app = Flask(__name__)
CORS(app)

@app.route('/analyze-food', methods=['POST'])
def analyze_food():
    # Accepts an image upload but returns deterministic mock results for testing
    try:
        # Optional: inspect uploaded file
        _ = request.files.get('image')
    except Exception:
        pass

    return jsonify({
        "status": "Success",
        "food_matched_profile": "default",
        "detections_found": [
            {"object": "bowl", "confidence": 0.92}
        ],
        "metrics": {
            "estimated_weight_kg": 2.5,
            "freshness_score": 0.85,
            "shelf_life_remaining_hours": 4.2
        }
    })

if __name__ == '__main__':
    # Listen on all interfaces so browser (Edge) can reach it at 127.0.0.1
    app.run(host='0.0.0.0', port=5001, debug=True)
