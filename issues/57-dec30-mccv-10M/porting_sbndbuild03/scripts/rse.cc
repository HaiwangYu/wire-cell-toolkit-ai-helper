// rse: read CAF paths on stdin; per event print  path run subrun event wc_split wc_snap;  per bad file  ERR path reason
#include <TFile.h>
#include <TTree.h>
#include <TBranch.h>
#include <TLeaf.h>
#include <TError.h>
#include <iostream>
#include <memory>
#include <string>
int main() {
  gErrorIgnoreLevel = kError; std::string p;
  while (std::getline(std::cin, p)) {
    std::unique_ptr<TFile> f(TFile::Open(p.c_str())); std::string err, out; 
    if (!f || f->IsZombie()) err = "open"; else if (f->TestBit(TFile::kRecovered)) err = "recovered";
    else {
      TTree* t[3]; const char* tn[3] = {"recTree", "recTreeWireCell", "recTreeWireCell_dv2snap"};
      for (int k = 0; k < 3; k++) { t[k] = f->Get<TTree>(tn[k]); if (!t[k]) err = std::string("no ") + tn[k]; }
      const char* bn[5] = {"rec.hdr.run", "rec.hdr.subrun", "rec.hdr.evt", "wc.valid", "wc.valid"}; int ti[5] = {0, 0, 0, 1, 2};
      TBranch* b[5];
      if (err.empty() && (t[0]->GetEntries() != t[1]->GetEntries() || t[0]->GetEntries() != t[2]->GetEntries())) err = "tree lengths differ";
      for (int k = 0; k < 5 && err.empty(); k++) { b[k] = t[ti[k]]->GetBranch(bn[k]); if (!b[k]) err = std::string("no branch ") + bn[k]; }
      for (Long64_t i = 0; err.empty() && i < t[0]->GetEntries(); i++) {
        out += p;
        for (int k = 0; k < 5; k++) {
          if (b[k]->GetEntry(i) <= 0) { err = "read"; break; }
          out += "\t" + std::to_string((long long) static_cast<TLeaf*>(b[k]->GetListOfLeaves()->At(0))->GetValueLong64());
        }
        out += "\n";
      }
    }
    if (err.empty()) std::cout << out; else std::cout << "ERR\t" << p << "\t" << err << "\n";
    std::cout.flush();
  }
}
