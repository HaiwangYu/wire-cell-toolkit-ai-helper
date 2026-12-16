// Issue 56: several live WireCell::Main objects in one process, as an art job with several WireCellToolkit modules has.
// Every Main is set up and initialized the way larwirecell's WCLS tool does it (one after the other, all stay alive),
// then each is run once per "event" (RUN=n, default 0 = only initialize).
//   multimain <plugins,comma> <app> <cfg1> [<cfg2> ...]      a cfg is file[,V:key=str][,C:key=code][,A:app]...
#include "WireCellApps/Main.h"
#include "WireCellUtil/Exceptions.h"
#include <cstdlib>
#include <iostream>
#include <memory>
#include <sstream>
#include <vector>
static std::vector<std::string> split(const std::string& s, char c)
{
    std::vector<std::string> r; std::stringstream ss(s); std::string x;
    while (std::getline(ss, x, c)) r.push_back(x);
    return r;
}
int main(int argc, char** argv)
{
    std::vector<std::unique_ptr<WireCell::Main>> mains;
    int rc = 0;
    for (int i = 3; i < argc; ++i) {
        auto parts = split(argv[i], ',');
        mains.push_back(std::make_unique<WireCell::Main>());
        auto& m = *mains.back();
        if (getenv("WCLOG")) { m.add_logsink("stderr", getenv("WCLOG")); m.set_loglevel("", getenv("WCLOG")); }
        for (auto p : split(argv[1], ',')) m.add_plugin(p);
        std::string app = argv[2];
        for (const auto& x : parts) if (x.rfind("A:", 0) == 0) app = x.substr(2);
        m.add_app(app);
        m.add_config(parts[0]);
        for (size_t k = 1; k < parts.size(); ++k) {
            if (parts[k][0] == 'A') continue;
            auto eq = parts[k].find('=');
            auto key = parts[k].substr(2, eq - 2), val = parts[k].substr(eq + 1);
            if (parts[k][0] == 'V') m.add_var(key, val); else m.add_code(key, val);
        }
        try { m.initialize(); std::cout << "Main " << i - 2 << ": initialized" << std::endl; }
        catch (WireCell::Exception& e) {
            std::cout << "Main " << i - 2 << ": EXCEPTION " << errstr(e) << std::endl; rc = 1; break;
        }
    }
    const int nrun = getenv("RUN") ? atoi(getenv("RUN")) : 0;
    if (!rc) for (int e = 0; e < nrun; ++e) for (size_t i = 0; i < mains.size(); ++i) {
        (*mains[i])(); std::cout << "event " << e << ": Main " << i + 1 << " ran" << std::endl;
    }
    std::cout << (rc ? "RESULT: FAILED" : "RESULT: OK") << std::endl;
    return rc;
}
