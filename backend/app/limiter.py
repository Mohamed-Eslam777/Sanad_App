"""
Rate-limiter singleton for the Sanad API.

Kept in its own module so that both main.py and individual route files
can import `limiter` without creating circular dependencies
(main.py → app.routes.* → limiter  vs  main.py → limiter ← app.routes.*).
"""

from slowapi import Limiter
from slowapi.util import get_remote_address

# A single shared Limiter instance — imported by main.py (to attach to the
# app and register the error handler) and by any route that needs limiting.
limiter = Limiter(key_func=get_remote_address)
