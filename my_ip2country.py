#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# Description: For Python 3+
import os
import sys

try:
    import pycountry
except ImportError:
    pycountry = None


progname =  os.path.basename(sys.argv[0])
wspace = ''.join([" "]*len(progname))

usage_short="""
Usage: %s IP [IP ...] [-o OUTFILE]
"""%(progname)

usage_ext="""
Description:

OPTIONS:
  -o OUTFILE    Output the result to OUTFILE
  -l LISTFILE   Set the listfile with IPs
  -show-eu      Show whether it is an EU member state (EU / non-EU)
  -q            Quiet mode
  -h, --help    Print this help message and exit

Created 2016-01-28, updated 2020-07-11, Nanjiang Shu 
"""
usage_exp="""
Examples:
"""

eu_country_list = [#{{{
"Austria",
"Belgium",
"Bulgaria",
"Croatia",
"Cyprus",
"Czech Republic",
"Czechia",
"Denmark",
"Estonia",
"Finland",
"France",
"Germany",
"Greece",
"Hungary",
"Ireland",
"Italy",
"Latvia",
"Lithuania",
"Luxembourg",
"Malta",
"Netherlands",
"Poland",
"Portugal",
"Romania",
"Slovakia",
"Slovenia",
"Spain",
"Sweden"
]
#}}}
eu_country_set = set(eu_country_list)
# ISO 3166 alpha-2 codes of the 27 EU member states (eu_country_list).
# Matching on the code does not depend on which spelling the backend or
# pycountry uses (e.g. "Czechia" vs "Czech Republic").
eu_iso_set = {
    "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR",
    "HU", "IE", "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK",
    "SI", "ES", "SE",
}

def GetOptValue(argv, i):#{{{
    """Return (value of option argv[i], index of next argument)."""
    if i + 1 >= len(argv):
        print("Error! Option %s requires a value" % argv[i], file=sys.stderr)
        sys.exit(1)
    return (argv[i+1], i + 2)
#}}}
def ReadIDList(infile):#{{{
    """Read the first whitespace-separated field of each non-empty line."""
    idList = []
    with open(infile) as fpin:
        for line in fpin:
            fields = line.split()
            if fields:
                idList.append(fields[0])
    return idList
#}}}
def PrintHelp(fpout=sys.stdout):#{{{
    print(usage_short, file=fpout)
    print(usage_ext, file=fpout)
    print(usage_exp, file=fpout)#}}}

MMDB_CANDIDATES = [#{{{
    os.environ.get("GEOIP_COUNTRY_DB", ""),
    os.path.join(os.path.dirname(os.path.realpath(__file__)), "GeoLite2-Country.mmdb"),
    "/usr/share/GeoIP/GeoLite2-Country.mmdb",
    "/var/lib/GeoIP/GeoLite2-Country.mmdb",
    "/usr/local/share/GeoIP/GeoLite2-Country.mmdb",
    "/data3/GeoIP/GeoLite2-Country.mmdb",
]#}}}

def GetCountryLookup():#{{{
    """Return a function ip -> (ISO alpha-2 code, English name or None).
    Backends tried in order: geoip2 + GeoLite2-Country.mmdb, maxminddb,
    legacy python-geoip."""
    # geoip2fast ships its own database: no download or license key needed
    try:
        from geoip2fast import GeoIP2Fast
        geo = GeoIP2Fast(verbose=False)
        def lookup_fast(ip):
            r = geo.lookup(ip)
            return (r.country_code, r.country_name)
        return lookup_fast
    except ImportError:
        pass
    mmdb = next((f for f in MMDB_CANDIDATES if f and os.path.isfile(f)), None)
    if mmdb is not None:
        try:
            import geoip2.database
            reader = geoip2.database.Reader(mmdb)
            def lookup(ip):
                c = reader.country(ip).country
                return (c.iso_code, c.name)
            return lookup
        except ImportError:
            pass
        try:
            import maxminddb
            reader = maxminddb.open_database(mmdb)
            def lookup(ip):
                rec = reader.get(ip)
                if rec and "country" in rec:
                    c = rec["country"]
                    return (c["iso_code"], c.get("names", {}).get("en"))
                return (None, None)
            return lookup
        except ImportError:
            pass
    try:
        from geoip import geolite2
        return lambda ip: (geolite2.lookup(ip).country, None)
    except ImportError:
        pass
    has_mod = []
    for m in ("geoip2fast", "geoip2", "maxminddb", "geoip"):
        try:
            __import__(m)
            has_mod.append(m)
        except ImportError:
            pass
    print("Diagnostics: python=%s" % sys.executable, file=sys.stderr)
    print("  importable modules: %s" % (", ".join(has_mod) or "none"), file=sys.stderr)
    print("  GeoLite2-Country.mmdb found: %s" % (mmdb or "no (searched: %s)" % ", ".join(f for f in MMDB_CANDIDATES if f)), file=sys.stderr)
    print("Error! No GeoIP backend available. Easiest: pip install geoip2fast\n"
          "Or install one of:\n"
          "  pip install geoip2   (or maxminddb) and put GeoLite2-Country.mmdb\n"
          "  next to this script, in /usr/share/GeoIP, or set $GEOIP_COUNTRY_DB;\n"
          "  or pip install python-geoip-geolite2", file=sys.stderr)
    sys.exit(1)
#}}}

# codes GeoIP databases use for "no real country"
PLACEHOLDER_CODES = {"ZZ", "XX", "EU", "AP", "A1", "A2", "O1"}

def IP2Country(ipList, fpout):#{{{
    lookup = GetCountryLookup()
    for ip in ipList:
        country = "N/A"
        code = None
        try:
            code, name = lookup(ip)
        except Exception:
            code, name = None, None
        # only trust real ISO alpha-2 codes; backends return placeholders
        # for private/reserved/unknown IPs, which must stay "N/A"
        if not (isinstance(code, str) and len(code) == 2 and code.isalpha()) \
                or code.upper() in PLACEHOLDER_CODES:
            code = None
        if code is not None:
            c = None
            if pycountry is not None:
                try:
                    # newer pycountry returns None for unknown codes (e.g. XK),
                    # older releases raise KeyError
                    c = pycountry.countries.get(alpha_2=code)
                except (KeyError, LookupError):
                    c = None
            if c is not None:
                country = c.name
            elif name:
                # fall back to the backend's own name instead of "N/A"
                country = name
            else:
                # no name at all: show the code, so the row and the EU flag agree
                country = code.upper()
        fpout.write("%s\t%s"%(ip, country))
        if g_params['isShowEU']:
            if (code and code.upper() in eu_iso_set) or country in eu_country_set:
                fpout.write("\tEU")
            else:
                fpout.write("\tnon-EU")

        fpout.write("\n")
#}}}
def main(g_params):#{{{
    argv = sys.argv
    numArgv = len(argv)
    if numArgv < 2:
        PrintHelp()
        return 1

    outpath = "./"
    outfile = ""
    ipListFile = ""
    ipList = []

    i = 1
    isNonOptionArg=False
    while i < numArgv:
        if isNonOptionArg == True:
            ipList.append(argv[i])
            isNonOptionArg = False
            i += 1
        elif argv[i] == "--":
            isNonOptionArg = True
            i += 1
        elif argv[i][0] == "-":
            if argv[i] in ["-h", "--help"]:
                PrintHelp()
                return 1
            elif argv[i] in ["-o", "--o", "-outfile"]:
                (outfile, i) = GetOptValue(argv, i)
            elif argv[i] in ["-outpath", "--outpath"]:
                (outpath, i) = GetOptValue(argv, i)
            elif argv[i] in ["-l", "--l"] :
                (ipListFile, i) = GetOptValue(argv, i)
            elif argv[i] in ["-q", "--q"]:
                g_params['isQuiet'] = True
                i += 1
            elif argv[i] in ["-show-eu", "--show-eu"]:
                g_params['isShowEU'] = True
                i += 1
            else:
                print("Error! Wrong argument:", argv[i], file=sys.stderr)
                return 1
        else:
            ipList.append(argv[i])
            i += 1


    if ipListFile != "":
        ipList += ReadIDList(ipListFile)
    fpout = open(outfile, "w") if outfile != "" else sys.stdout

    IP2Country(ipList, fpout)

    if fpout is not sys.stdout:
        fpout.close()

#}}}

def InitGlobalParameter():#{{{
    g_params = {}
    g_params['isQuiet'] = True
    g_params['isShowEU'] = False
    return g_params
#}}}
if __name__ == '__main__' :
    g_params = InitGlobalParameter()
    sys.exit(main(g_params))
