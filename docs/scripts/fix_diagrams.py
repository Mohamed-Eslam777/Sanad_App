import base64
import zlib
import urllib.request
import os

mermaid_code = """%%{init: {'theme': 'default', 'themeCSS': 'body { background-color: white !important; }'}}%%
sequenceDiagram
    autonumber
    actor Caller as Caller (Repository/Cubit)
    participant ApiClient as ApiClient (Interceptor)
    participant RawHttp as Raw HTTP Client (Sandbox)
    participant Server as Sanad Backend
    participant Storage as Secure Storage

    Caller->>ApiClient: send(request)
    ApiClient->>Storage: read(access_token)
    Storage-->>ApiClient: access_token
    ApiClient->>Server: HTTP Request + Bearer Token
    Server-->>ApiClient: 401 Unauthorized (Token Expired)
    
    Note over ApiClient, RawHttp: Critical Anti-Recursion Design
    ApiClient->>RawHttp: _tryRefreshViaPlainHttp()
    RawHttp->>Storage: read(refresh_token)
    Storage-->>RawHttp: refresh_token
    RawHttp->>Server: POST /auth/refresh
    
    alt Refresh Success
        Server-->>RawHttp: 200 OK + New Tokens
        RawHttp->>Storage: write(access_token)
        RawHttp->>Storage: write(refresh_token)
        RawHttp-->>ApiClient: success
        
        Note over ApiClient: Request Cloning
        ApiClient->>ApiClient: clone(original_request)
        ApiClient->>ApiClient: inject(new_access_token)
        
        ApiClient->>Server: HTTP Retry Request + New Bearer Token
        Server-->>ApiClient: 200 OK (Data)
        ApiClient-->>Caller: 200 OK (Data)
    else Refresh Failure
        Server-->>RawHttp: 401 Unauthorized
        RawHttp->>Storage: delete(tokens)
        RawHttp-->>ApiClient: failure
        ApiClient-->>Caller: 401 Unauthorized (Forces Logout)
    end
"""

def generate_image():
    # Compress with zlib
    compressed = zlib.compress(mermaid_code.encode('utf-8'))
    # URL-safe base64 encode
    b64 = base64.urlsafe_b64encode(compressed).decode('utf-8')

    url = f"https://kroki.io/mermaid/png/{b64}"
    
    # Optional styling using Kroki's parameter
    url += "?background=FFFFFF"
    
    output_path = os.path.join(os.path.dirname(__file__), "images", "token_refresh.png")
    
    # Ensure directory exists
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    
    print(f"Downloading from {url}")

    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    try:
        with urllib.request.urlopen(req) as response:
            with open(output_path, "wb") as f:
                f.write(response.read())
        print(f"Successfully generated {output_path}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    generate_image()
