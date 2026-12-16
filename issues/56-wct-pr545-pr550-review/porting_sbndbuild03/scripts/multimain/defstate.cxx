// Issue 56: does default_configuration() of a component change once it has been configured?  PR #550 hashes
// (default_configuration() + user config) to decide whether a second Main configures a shared component "identically";
// the second Main calls default_configuration() on the ALREADY CONFIGURED instance.
//   defstate <plugins,comma> <app> <compiled cfg.json>     (the cfg as one Main would load it)
#include "WireCellApps/Main.h"
#include "WireCellIface/IConfigurable.h"
#include "WireCellUtil/NamedFactory.h"
#include "WireCellUtil/Persist.h"
#include "WireCellUtil/Configuration.h"
#include <iostream>
#include <map>
#include <sstream>
using namespace WireCell;
static std::string js(const Configuration& c) { Json::StreamWriterBuilder w; w["indentation"] = ""; return Json::writeString(w, c); }
int main(int argc, char** argv)
{
    auto all = Persist::load(argv[3]);
    Main m; std::stringstream ss(argv[1]); std::string p;
    while (std::getline(ss, p, ',')) m.add_plugin(p);
    m.add_app(argv[2]); m.add_config(argv[3]);
    m.initialize();
    int n = 0, bad = 0;
    for (auto c : all) {
        const std::string t = c["type"].asString(), nm = c["name"].asString();
        auto used = Factory::find_maybe<IConfigurable>(t, nm);
        if (!used) continue;   // not an IConfigurable: lookup would throw
        auto fresh = Factory::lookup<IConfigurable>(t, "never-configured-" + nm);
        if (!used || !fresh) continue;
        ++n;
        auto merged = [&](IConfigurable::pointer o) { auto d = o->default_configuration(); Configuration u = c["data"]; if (d.isNull()) return u; update(d, u); return d; };
        auto a = merged(fresh), b = merged(used);
        if (js(a) == js(b)) continue;
        ++bad; std::cout << "CHANGED " << t << ":" << nm << "  keys:";
        std::map<std::string, int> ks; for (auto k : a.getMemberNames()) ks[k]; for (auto k : b.getMemberNames()) ks[k];
        int shown = 0; for (auto& [k, _] : ks) if (js(a[k]) != js(b[k]) && shown++ < 4) std::cout << " " << k << " (" << js(a[k]).substr(0, 40) << " -> " << js(b[k]).substr(0, 40) << ")";
        std::cout << (shown > 4 ? " ... " + std::to_string(shown) + " keys" : "") << std::endl;
    }
    std::cout << "SUMMARY " << n << " configurables, " << bad << " whose merged configuration changes after configure()" << std::endl;
}
