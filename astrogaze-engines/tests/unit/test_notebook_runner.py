import json
from pathlib import Path
import nbformat
import pytest
from astrogaze_engines import notebook


@pytest.fixture
def runner_directory(monkeypatch):
    directory=notebook.PROJECT/'cache/test_notebook_runner'
    (directory/'reports').mkdir(parents=True,exist_ok=True)
    monkeypatch.setattr(notebook,'PROJECT',directory)
    return directory


def test_kernel_captures_actual_stream_and_expression(runner_directory):
    nb=nbformat.v4.new_notebook(cells=[nbformat.v4.new_code_cell("print('actual kernel stream')\n6*7")])
    destination=runner_directory/'successful_probe.ipynb'
    notebook.execute_inprocess(nb,destination)
    saved=nbformat.read(destination,as_version=4)
    assert saved.cells[0].execution_count==1
    assert any(o.output_type=='stream' and 'actual kernel stream' in o.text for o in saved.cells[0].outputs)
    assert any(o.output_type=='execute_result' and o.data['text/plain']=='42' for o in saved.cells[0].outputs)


def test_notebook_failure_is_saved_and_explicitly_blocked(runner_directory,monkeypatch):
    nb=nbformat.v4.new_notebook(cells=[nbformat.v4.new_code_cell("raise ValueError('intentional runner regression probe')")])
    destination=runner_directory/'failure_probe.ipynb'
    monkeypatch.setattr(notebook,'build_notebook',lambda:(nb,destination,1))
    with pytest.raises(RuntimeError,match='intentional runner regression probe'):
        notebook.run_notebook()
    status=json.loads((runner_directory/'reports/notebook_execution.json').read_text())
    assert status['status']=='BLOCKED' and 'intentional runner regression probe' in status['error']
    saved=nbformat.read(destination,as_version=4)
    assert any(o.output_type=='error' and o.ename=='ValueError' for o in saved.cells[0].outputs)
