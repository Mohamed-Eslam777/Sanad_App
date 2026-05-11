import pytest
from httpx import AsyncClient

@pytest.mark.asyncio
async def test_api_docs_available(async_client: AsyncClient):
    """Test that the OpenAPI documentation is automatically generated and available."""
    response = await async_client.get("/docs")
    assert response.status_code == 200

@pytest.mark.asyncio
async def test_non_existent_route(async_client: AsyncClient):
    """Test that a non-existent route returns 404 Not Found."""
    response = await async_client.get("/route-that-does-not-exist")
    assert response.status_code == 404
