import asyncio
import os
import sys

# Ensure the backend directory is in the python path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from app.core.scheduler import send_daily_engagement_push

async def main():
    print("Sending manual push notification...")
    await send_daily_engagement_push()
    print("Done!")

if __name__ == "__main__":
    asyncio.run(main())
