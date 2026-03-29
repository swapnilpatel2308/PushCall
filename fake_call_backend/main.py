from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI()

# Configure CORS middleware to allow all origins
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allows all origins
    allow_credentials=True,
    allow_methods=["*"],  # Allows all methods
    allow_headers=["*"],  # Allows all headers
)

@app.post("/token")
async def receive_token(request: Request):
    """
    A POST route that receives all incoming parameters (JSON body, query parameters, etc.)
    and returns them as a response.
    """
    try:
        # Try to get the JSON body if present
        json_data = await request.json()
    except:
        json_data = None

    # Get query parameters
    query_params = request.query_params

    print(f"Received JSON data: {json_data}")
    print(f"Received query parameters: {dict(query_params)}")
    return {
        "success": True
    }


@app.post("/acknowledged")
async def receive_acknowledged(request: Request):
    try:
        # Try to get the JSON body if present
        json_data = await request.json()
    except:
        json_data = None

    # Get query parameters
    query_params = request.query_params

    print(f"Received JSON data: {json_data}")
    print(f"Received query parameters: {dict(query_params)}")
    return {
        "success": True
    }
