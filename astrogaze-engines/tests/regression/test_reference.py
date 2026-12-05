from astrogaze_engines.validation import run_reference_validation


def test_independent_jpl_reference():
    result=run_reference_validation()
    assert len(result['cases'])==16
    assert result['maximum_angular_error_arcsec']<result['acceptance_tolerance_arcsec']
    assert max(result['rise_set_error_seconds'])<60
