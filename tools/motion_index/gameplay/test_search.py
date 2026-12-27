"""Run with python3 test_search.py from the gameplay directory."""
import unittest
from find_move import dbopen,lookup,get
class TestIndex(unittest.TestCase):
    def setUp(self):
        self.db=dbopen()
        self.addCleanup(self.db.close)
    def ids(self,words,expand=False):
        sql,keys=lookup(self.db,words.split(),expand)
        return {i for i, in self.db.execute(sql,keys)}
    def test_routes(self):
        for path,total in self.db.execute('select path,n from tree'):
            self.assertEqual(len(self.ids(path.replace(' ','-'))),total,path)
    def test_strikes(self):
        for words,total in [('punch',41),('kick',86),('kick normal',21),('kick style:side',18),
                            ('kick upward',43),('kick from-above',22),('kick --safe',81)]:
            self.assertEqual(len(self.ids(words.replace('--safe','safe'))),total,words)
        self.assertEqual(self.ids('kick upward rising tag:jump'),{'N0586','N1814'})
        self.assertEqual(len(self.ids('kick',True)),174)
        self.assertEqual(len(self.ids('punch',True)),624)
    def test_variants(self):
        for seed,other in [('N0556','N4283'),('N1986','N4571')]:
            a,b=[get(self.db,i) for i in (seed,other)]
            self.assertIn(other,dict(a['strike']['matches']))
            self.assertNotEqual(a['strike']['source'],b['strike']['source'])
            self.assertNotEqual(a['pace'],b['pace'])
if __name__=='__main__':unittest.main()
