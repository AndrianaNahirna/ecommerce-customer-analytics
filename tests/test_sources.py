import csv
from pathlib import Path
import tempfile
import unittest
from src.sources import SOURCES
from run_all import validate_files, EXPORTS

class SourceTests(unittest.TestCase):
    def test_manifest(self):
        self.assertEqual(len(SOURCES),9)
        self.assertEqual(len({v[0] for v in SOURCES.values()}),9)
        self.assertEqual(SOURCES['orders'][1][0],'order_id')
    def test_missing(self):
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises(FileNotFoundError): validate_files(Path(d))
    def test_valid_headers(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            for filename,cols in SOURCES.values():
                with (root/filename).open('w',encoding='utf8',newline='') as f: csv.writer(f).writerow(cols)
            validate_files(root)
            (root/SOURCES['orders'][0]).write_text('wrong,header\n',encoding='utf8')
            with self.assertRaises(ValueError): validate_files(root)
    def test_no_customer_level_export(self):
        self.assertNotIn('rfm_customers',EXPORTS)
        self.assertNotIn('order_fact',EXPORTS)

if __name__=='__main__': unittest.main()
