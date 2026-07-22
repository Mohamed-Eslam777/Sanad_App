from dotenv import load_dotenv
load_dotenv()
from sqlmodel import Session, select, text
from app.database import engine
from app.models.help_request import HelpRequest

with Session(engine) as session:
    # Test A: INSERT without specifying status, verify default works
    hr = HelpRequest(
        individual_id=89,
        request_type="test",
        description="verification row - default status test",
        location="test",
    )
    session.add(hr)
    session.commit()
    session.refresh(hr)
    print(f"INSERTED: id={hr.id} status={hr.status!r} type={type(hr.status).__name__}")

    # Test B: raw SQL confirms what's actually stored
    raw = session.exec(text(f"SELECT status FROM helprequest WHERE id = {hr.id}")).first()
    print(f"RAW SQL SELECT: {raw!r}")

    # Test C: PG enum type values
    enum_vals = session.exec(text("SELECT unnest(enum_range(NULL::helprequeststatus))")).all()
    print(f"PG ENUM VALUES: {[v[0] for v in enum_vals]}")

    # cleanup
    session.delete(hr)
    session.commit()
    print("Cleanup done - test row deleted")
