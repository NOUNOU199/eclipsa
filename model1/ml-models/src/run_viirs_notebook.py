"""Build and execute the reproducible local VIIRS notebook with the active Python."""
import os
from pathlib import Path
import sys
import nbformat
from nbclient import NotebookClient
from .viirs_annual import ROOT


def main():
    sections = [
        ("Dataset loading", "from pathlib import Path\nimport sys, json\nimport numpy as np\nimport pandas as pd\nimport matplotlib.pyplot as plt\nroot = Path.cwd()\nif root.name == 'notebooks': root = root.parent\nsys.path.insert(0, str(root))\nfrom src.viirs_annual import run, extract, digest\nfrom src.train import load_cleaned, load_partitions\noriginal = pd.read_csv(root/'data/processed/cleaned_data.csv', dtype={'measurement_id':'string','station_id':'string'})\nprotected = [root/'data/processed/cleaned_data.csv', root/'data/processed/baseline_split.csv', root/'data/raw/GaN2025.csv', root/'models/catboost_baseline.cbm', root/'models/catboost_baseline.json']\nbefore = {str(p):digest(p) for p in protected}\nprint(original.shape)\ndisplay(original.head())"),
        ("Raster inspection and real satellite sampling", "candidate, audit, summary = run(root.parents[1])\ndisplay(pd.DataFrame({k:{f:v[f] for f in ['dimensions','crs','resolution','bounds','nodata','dtype','valid_pixel_count','minimum','maximum','mean']} for k,v in audit.items()}).T)\nprint('Full metadata/tags: reports/viirs_data_audit.json')"),
        ("Coordinate and coverage validation", "display(candidate.viirs_sample_status.value_counts())\ninside = candidate.loc[candidate.viirs_in_tile]\ndisplay(inside[['measurement_id','latitude','longitude','reported_region','viirs_avg_rade9h','viirs_cf_cvg','viirs_cvg','viirs_sample_status']])\ntrain, test = load_partitions(load_cleaned())\npartition = pd.concat([train[['measurement_id','spatial_group']].assign(partition='train'),test[['measurement_id','spatial_group']].assign(partition='test')])\nmatched = candidate.loc[candidate.viirs_qc_pass].merge(partition,on='measurement_id',validate='one_to_one')\ndisplay(matched.groupby('partition').agg(rows=('measurement_id','size'),groups=('spatial_group','nunique')))"),
        ("Missing-value analysis", "features = ['viirs_avg_rade9h','viirs_cf_cvg','viirs_cvg']\ndisplay(candidate[features].isna().sum().rename('missing'))\nprint('Outside tile is missing coverage, never zero darkness. Raw samples remain separate from QC decisions.')"),
        ("Feature distributions", "valid = candidate.loc[candidate.viirs_qc_pass]\ndisplay(valid[features + ['sqm_mag_arcsec2']].describe())\nfig, axes = plt.subplots(1,2,figsize=(10,3))\nvalid.viirs_avg_rade9h.hist(ax=axes[0],bins=4)\naxes[0].set(xlabel='VIIRS radiance (nW/cm²/sr)',ylabel='Records',title='QC subset: descriptive only')\nvalid.viirs_cf_cvg.hist(ax=axes[1],bins=4)\naxes[1].set(xlabel='Cloud-free observations',ylabel='Records')\nplt.tight_layout()\nplt.show()"),
        ("Correlation analysis", "display(pd.DataFrame({m:valid[['viirs_avg_rade9h','sqm_mag_arcsec2']].corr(method=m).iloc[:,1] for m in ['pearson','spearman']}))\nplt.scatter(valid.viirs_avg_rade9h,valid.sqm_mag_arcsec2)\nplt.xlabel('VIIRS radiance (nW/cm²/sr)')\nplt.ylabel('Reported SQM (mag/arcsec²)')\nplt.title('Four screened records; repeated sites; no inferential claim')\nplt.show()"),
        ("Feature quality checks", "assert len(candidate) == len(original)\npd.testing.assert_frame_equal(original,candidate[list(original)])\nassert candidate.measurement_id.is_unique\nassert candidate.loc[candidate.viirs_qc_pass,'viirs_cf_cvg'].ge(3).all()\nassert candidate.loc[candidate.viirs_sample_status.eq('outside_tile'),features].isna().all().all()\nassert not candidate.viirs_training_eligible.any()\nprint('No labels synthesized, no source rows removed, no missing samples imputed.')"),
        ("Temporal compatibility assessment", "dates = pd.to_datetime(original.timestamp_utc,utc=True)\ndisplay(dates.dt.year.value_counts())\nprint(dates.min(),dates.max())\nfor layer, info in audit.items():\n    print(layer,info['tags']['default'].get('TIFFTAG_DOCUMENTNAME'),info['tags']['default'].get('TIFFTAG_DATETIME'))\nprint('BLOCKED: date-range filenames conflict with January source directories and February creation tags. Same filename year is insufficient. Annual context cannot represent a same-month measurement or prospective prediction. Four QC rows span only one training group and one test group.')"),
        ("Export and reproducibility checks", "restored = pd.read_csv(root/'data/processed/sqm_viirs_candidate.csv',dtype={'measurement_id':'string','station_id':'string'})\npd.testing.assert_frame_equal(original,restored[list(original)],check_exact=False,rtol=1e-12)\npaths = {k:root/v['copied_path'] for k,v in audit.items()}\nagain = extract(original,paths)\npd.testing.assert_frame_equal(candidate,again)\nassert before == {str(p):digest(p) for p in protected}\nprint('Repeated extraction identical. Protected inputs and baseline artifact unchanged.')"),
    ]
    nb=nbformat.v4.new_notebook()
    nb.cells=[nbformat.v4.new_markdown_cell('# 05 — Real VIIRS integration\n\nOffline audit of supplied EOG-style TIFFs. All results below use real observations and real raster pixels. Synthetic test fixtures are confined to unit tests. No enhanced training is justified.\n\nRun from the project root with `python -m src.run_viirs_notebook`. Raster definitions: [EOG](https://eogdata.mines.edu/products/vnl/index.html).')]
    for title, code in sections:
        nb.cells.extend([nbformat.v4.new_markdown_cell('## '+title),nbformat.v4.new_code_cell(code)])
    nb.metadata['kernelspec']={'display_name':'Python 3','language':'python','name':'python3'}
    destination=ROOT/'notebooks/05_viirs_integration.ipynb'
    destination.parent.mkdir(exist_ok=True)
    nbformat.write(nb,destination)
    # Ensure the launched kernel uses the same environment as this runner.
    os.environ['PATH']=str(Path(sys.executable).parent)+os.pathsep+os.environ.get('PATH','')
    client=NotebookClient(nb,timeout=600,kernel_name='python3',resources={'metadata':{'path':str(ROOT)}})
    try:
        client.execute()
    finally:
        nbformat.write(nb,destination)
    print(f'Executed {destination}')


if __name__=='__main__':
    main()
