from app import status


def test_reports_ok():
    assert status() == "ok"
