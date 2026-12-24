# CrickSense backend (FastAPI + SQLite)

```bash
python -m venv venv && source venv/bin/activate     # Windows: venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                 # set CRICKSENSE_SECRET_KEY
pytest                                               # 42 tests
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

* Interactive API docs: http://localhost:8000/docs
* Endpoint reference: [`../docs/API.md`](../docs/API.md)
* All formulas and scoring weights: [`app/services/calculations.py`](app/services/calculations.py)
* The database (`cricksense.db`) and all tables are created automatically on first start.

See the main [README](../README.md) for the full setup, database design and limitations.
