import os
import docker
from flask import Flask, request, jsonify, render_template, abort

app = Flask(__name__)

# Load config
API_TOKEN = os.getenv("TOGGLE_API_TOKEN", "f9a8b13c72e4d0d0c3ab8e67a9b0c2d3")

def get_docker_client():
    try:
        return docker.from_env()
    except Exception as e:
        app.logger.error(f"Failed to connect to Docker socket: {e}")
        return None

def verify_token():
    token = request.args.get("token")
    if not token or token != API_TOKEN:
        abort(401, description="Invalid or missing API token.")

@app.route("/")
def index():
    verify_token()
    client = get_docker_client()
    if not client:
        return "Error connecting to Docker engine.", 500
    
    toggle_containers = []
    EXCLUDED_CONTAINERS = {"docker-toggle", "glance", "traefik", "cloudflared"}
    try:
        for container in client.containers.list(all=True):
            attrs = container.attrs
            name = attrs.get('Name', '').lstrip('/')
            if not name or name in EXCLUDED_CONTAINERS:
                continue
            
            config = attrs.get('Config', {}) or {}
            labels = config.get('Labels', {}) or {}
            display_name = labels.get("com.homeshell.display_name", name.replace("_", " ").replace("-", " ").title())
            
            state = attrs.get('State', {}) or {}
            status = state.get('Status', 'unknown')
            
            toggle_containers.append({
                "id": container.id[:12],
                "name": name,
                "display_name": display_name,
                "status": status
            })
    except Exception as e:
        return f"Error scanning containers: {e}", 500

    # Sort alphabetically by display name
    toggle_containers.sort(key=lambda x: x["display_name"])
    
    return render_template("index.html", containers=toggle_containers, token=API_TOKEN)

@app.route("/api/stats")
def stats_api():
    verify_token()
    client = get_docker_client()
    if not client:
        return jsonify({}), 500
        
    containers = client.containers.list()
    results = {}
    
    import concurrent.futures
    def get_container_mem(container):
        try:
            if container.status != 'running':
                return container.name, '0B'
            
            stats = container.stats(stream=False)
            memory_stats = stats.get('memory_stats', {})
            usage = memory_stats.get('usage', 0)
            
            if usage >= 1024 * 1024 * 1024:
                return container.name, f"{usage / (1024 * 1024 * 1024):.1f}GiB"
            else:
                return container.name, f"{usage / (1024 * 1024):.1f}MiB"
        except Exception:
            return container.name, '0B'

    with concurrent.futures.ThreadPoolExecutor(max_workers=20) as executor:
        futures = {executor.submit(get_container_mem, c): c for c in containers}
        for future in concurrent.futures.as_completed(futures):
            name, mem = future.result()
            if mem != '0B':
                results[name] = mem
                
    return jsonify(results)

@app.route("/api/toggle", methods=["POST"])
def toggle_container():
    # Verify token
    token = request.args.get("token")
    if not token or token != API_TOKEN:
        return jsonify({"error": "Unauthorized"}), 401
        
    data = request.json or {}
    container_name = data.get("container")
    action = data.get("action")
    
    if not container_name or action not in ["start", "stop"]:
        return jsonify({"error": "Invalid arguments"}), 400
        
    client = get_docker_client()
    if not client:
        return jsonify({"error": "Docker connection failed"}), 500
        
    EXCLUDED_CONTAINERS = {"docker-toggle", "glance", "traefik", "cloudflared"}
    if container_name in EXCLUDED_CONTAINERS:
        return jsonify({"error": "This critical container cannot be controlled"}), 403
        
    try:
        container = client.containers.get(container_name)
        if action == "start":
            container.start()
            new_status = "running"
        else:
            container.stop()
            new_status = "exited"
            
        return jsonify({
            "status": "success",
            "container": container_name,
            "state": new_status
        })
    except docker.errors.NotFound:
        return jsonify({"error": "Container not found"}), 404
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
