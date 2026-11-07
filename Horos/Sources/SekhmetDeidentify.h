// SekhVet Paket ES: De-identification profile for "Anonymize" (export, add, replace, burn).
//
// Horos only replaced the tags ticked in the dialog. Everything else stayed in the file: institution and address,
// station name and serial number, birth date (if not ticked), the original UIDs, all private tags, and anything
// inside sequences. This profile runs on every file after the user's replacements and follows
// DICOM PS3.15 Annex E (Basic Application Level Confidentiality Profile) with these options:
//   - Retain Patient Characteristics: sex, age, weight, size, species, breed, neutered
//   - Retain Longitudinal Temporal Information: dates stay unless the user replaced them in the dialog
//   - Clean Descriptors: study/series description and protocol name stay, the patient/owner name and IDs are cut out
//   - Retain Device Identity is NOT applied: station name, serial numbers and device UIDs are removed
//     (manufacturer, model and software version stay, they matter for image interpretation)
// Header-only, depends on GDCM + Foundation + CommonCrypto only, so SekhVet/test/anonymisierung-test.mm can use it.
//
// UIDs are remapped to 2.25.<HMAC-SHA256(salt, uid)>: the same original UID gives the same new UID on this
// installation (series and studies stay together, also over several exports), and without the salt nobody can
// link the new UID back to the original.

#ifndef SEKHMET_DEIDENTIFY_H
#define SEKHMET_DEIDENTIFY_H

#import <Foundation/Foundation.h>
#include <CommonCrypto/CommonHMAC.h>
#include <set>
#include <string>
#include <vector>
#include <GDCM/gdcmFile.h>
#include <GDCM/gdcmDataSet.h>
#include <GDCM/gdcmDataElement.h>
#include <GDCM/gdcmDataSetHelper.h>
#include <GDCM/gdcmSequenceOfItems.h>
#include <GDCM/gdcmItem.h>
#include <GDCM/gdcmTag.h>
#include <GDCM/gdcmVR.h>

namespace sekhvet_deid {

enum Action { kKeep, kRemove, kEmpty, kClean };

struct Result {
    bool mayHaveBurnedInText = false;   // pixel data may carry the patient name (screenshots, US, dose screens)
    std::string studyDescription;       // after cleaning, for the folder names
    std::string seriesDescription;
    NSStringEncoding encoding = NSISOLatin1StringEncoding;   // of the two descriptions
};

struct Context {
    NSData *salt = nil;                  // >= 16 bytes
    std::set<gdcm::Tag> userTags;        // top level: replaced in the dialog, left alone here
    bool removePrivateTags = true;
    NSStringEncoding encoding = NSISOLatin1StringEncoding;
    std::vector<std::string> identifyingWords;   // filled per file from name/ID/owner, cut out of descriptors
};

static inline gdcm::Tag T(uint16_t g, uint16_t e) { return gdcm::Tag(g, e); }

// PS3.15 Table E.1-1, Basic Profile minus the retained options above. Z = empty (type 2, keeps the IOD valid), X = remove.
static Action ActionFor(const gdcm::Tag &t)
{
    const uint16_t g = t.GetGroup(), e = t.GetElement();
    if (e == 0x0000) return kRemove;                                   // group lengths, wrong after editing
    if ((g & 0xFF00) == 0x5000) return kRemove;                        // curve data (retired)
    if ((g & 0xFF00) == 0x6000 && (g & 1) == 0) return kRemove;        // overlays: may carry annotations/names
    switch (((uint32_t)g << 16) | e) {
        // empty (type 2)
        case 0x00080050: case 0x00080090: case 0x00100010: case 0x00100020: case 0x00100030:
        case 0x00200010: case 0x00700084: case 0x00102297: case 0x00102299:
            return kEmpty;
        // descriptors: keep, but cut out name and IDs
        case 0x00081030: case 0x0008103E: case 0x00181030: case 0x00400254: case 0x00321060: case 0x00400007:
            return kClean;
        // remove
        case 0x00080081: case 0x00080080: case 0x00080082: case 0x00080092: case 0x00080094: case 0x00080096:
        case 0x0008009C: case 0x0008009D: case 0x00080201: case 0x00081010: case 0x00081040: case 0x00081041:
        case 0x00081048: case 0x00081049: case 0x00081050: case 0x00081052: case 0x00081060: case 0x00081062:
        case 0x00081070: case 0x00081072: case 0x00081080: case 0x00081084: case 0x00081110: case 0x00081111:
        case 0x00081120: case 0x00082111: case 0x00084000:
        case 0x00100021: case 0x00100022: case 0x00100024: case 0x00100026: case 0x00100027: case 0x00100028:
        case 0x00100032: case 0x00100033: case 0x00100034: case 0x00100035: case 0x00100050: case 0x00100101:
        case 0x00100102: case 0x00100200: case 0x00100212: case 0x00101000: case 0x00101001: case 0x00101002:
        case 0x00101005: case 0x00101040: case 0x00101050: case 0x00101060: case 0x00101080: case 0x00101081:
        case 0x00101090: case 0x00101100: case 0x00102150: case 0x00102152: case 0x00102154: case 0x00102155:
        case 0x00102160: case 0x00102180: case 0x001021B0: case 0x001021F0: case 0x00102294: case 0x00102295:
        case 0x00104000:
        case 0x00120010: case 0x00120020: case 0x00120021: case 0x00120030: case 0x00120031: case 0x00120040:
        case 0x00120042: case 0x00120050: case 0x00120051: case 0x00120071: case 0x00120072: case 0x00120081:
        case 0x00120082:
        case 0x00181000: case 0x00181002: case 0x00181004: case 0x00181005: case 0x00181007: case 0x00181008:
        case 0x00181009: case 0x0018100A: case 0x0018100B: case 0x00184000: case 0x0018700A: case 0x0018A003:
        case 0x00189367: case 0x00189373:
        case 0x00204000:
        case 0x00321030: case 0x00321032: case 0x00321033: case 0x00321066: case 0x00321067: case 0x00324000:
        case 0x00320012: case 0x00321020: case 0x00321021:
        case 0x00380004: case 0x00380010: case 0x00380011: case 0x00380014: case 0x0038001E: case 0x00380040:
        case 0x00380060: case 0x00380061: case 0x00380062: case 0x00380300: case 0x00380400: case 0x00380500:
        case 0x00384000:
        case 0x00400001: case 0x00400006: case 0x00400009: case 0x0040000B: case 0x00400010: case 0x00400011:
        case 0x00400012: case 0x00400241: case 0x00400242: case 0x00400243: case 0x00400253: case 0x00400275:
        case 0x00400280: case 0x00400555: case 0x00401001: case 0x00401004: case 0x00401005: case 0x00401010:
        case 0x00401011: case 0x00401101: case 0x00401102: case 0x00401103: case 0x00401104: case 0x00401400:
        case 0x00402001: case 0x00402008: case 0x00402009: case 0x00402010: case 0x00402011: case 0x00402016:
        case 0x00402017: case 0x00402400: case 0x00403001: case 0x0040A027: case 0x0040A073: case 0x0040A075:
        case 0x0040A078: case 0x0040A07A: case 0x0040A07C: case 0x0040A088: case 0x0040A123: case 0x0040A730:
        case 0x00700086: case 0x00880200: case 0x00880906: case 0x00880910: case 0x00880912:
        case 0x04000402: case 0x04000403: case 0x04000404: case 0x04000550: case 0x04000561: case 0x0400FFFA:
        case 0x4008010C: case 0x40080114: case 0x40080119: case 0x4008011A: case 0x40084000:
        case 0xFFFAFFFA:
            return kRemove;
        default:
            return kKeep;
    }
}

// UIDs that name a class or an encoding, not an instance: never remap
static bool IsClassUID(const gdcm::Tag &t)
{
    switch (((uint32_t)t.GetGroup() << 16) | t.GetElement()) {
        case 0x00020002: case 0x00020010: case 0x00020012: case 0x00041510: case 0x00041512:
        case 0x00080016: case 0x0008001A: case 0x0008001B: case 0x00080062: case 0x0008010C: case 0x00081150:
        case 0x0008115A: case 0x04000010: case 0x04000510:
            return true;
        default:
            return false;
    }
}

static std::string TrimValue(const char *p, size_t n)
{
    while (n > 0 && (p[n - 1] == '\0' || p[n - 1] == ' ')) n--;
    size_t s = 0;
    while (s < n && p[s] == ' ') s++;
    return std::string(p + s, n - s);
}

static std::string ValueOf(const gdcm::DataSet &ds, const gdcm::Tag &t)
{
    if (!ds.FindDataElement(t)) return "";
    const gdcm::ByteValue *bv = ds.GetDataElement(t).GetByteValue();
    return bv ? TrimValue(bv->GetPointer(), bv->GetLength()) : "";
}

static std::string MapOneUID(const std::string &uid, NSData *salt)
{
    if (uid.empty() || uid.compare(0, 14, "1.2.840.10008.") == 0) return uid;   // DICOM well-known UID
    unsigned char mac[CC_SHA256_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA256, salt.bytes, salt.length, uid.data(), uid.size(), mac);
    unsigned __int128 v = 0;
    for (int i = 0; i < 16; i++) v = (v << 8) | mac[i];
    if (v == 0) v = 1;
    char digits[48]; int n = 0;
    while (v > 0) { digits[n++] = (char)('0' + (int)(v % 10)); v /= 10; }
    std::string out = "2.25.";
    while (n > 0) out += digits[--n];
    return out;
}

static std::string MapUIDValue(const std::string &value, NSData *salt)
{
    std::string out, part;
    size_t start = 0;
    for (;;) {
        size_t bs = value.find('\\', start);
        part = TrimValue(value.data() + start, (bs == std::string::npos ? value.size() : bs) - start);
        out += MapOneUID(part, salt);
        if (bs == std::string::npos) break;
        out += '\\';
        start = bs + 1;
    }
    return out;
}

static void SetValue(gdcm::DataElement &de, std::string v, char pad)
{
    if (v.size() % 2) v += pad;
    de.SetByteValue(v.data(), (uint32_t)v.size());
}

// Collect the words that must not survive in descriptors: patient name parts, IDs, owner, accession
static void CollectIdentifyingWords(const gdcm::DataSet &ds, Context &c)
{
    c.identifyingWords.clear();
    const gdcm::Tag tags[] = { T(0x0010,0x0010), T(0x0010,0x0020), T(0x0010,0x1000), T(0x0010,0x1001), T(0x0010,0x1005),
                               T(0x0010,0x2297), T(0x0008,0x0050), T(0x0020,0x0010) };
    for (const gdcm::Tag &t : tags) {
        std::string v = ValueOf(ds, t), w;
        for (size_t i = 0; i <= v.size(); i++) {
            char ch = i < v.size() ? v[i] : '^';
            if (ch == '^' || ch == '=' || ch == '\\' || ch == ' ' || ch == ',') {
                if (w.size() >= 3) c.identifyingWords.push_back(w);
                w.clear();
            } else w += ch;
        }
    }
}

static bool CleanDescriptor(gdcm::DataElement &de, const Context &c)
{
    const gdcm::ByteValue *bv = de.GetByteValue();
    if (!bv || c.identifyingWords.empty()) return false;
    std::string raw = TrimValue(bv->GetPointer(), bv->GetLength());
    NSString *s = [[[NSString alloc] initWithBytes:raw.data() length:raw.size() encoding:c.encoding] autorelease];
    if (!s) s = [[[NSString alloc] initWithBytes:raw.data() length:raw.size() encoding:NSISOLatin1StringEncoding] autorelease];
    if (!s) return false;
    NSString *orig = s;
    for (const std::string &w : c.identifyingWords) {
        NSString *word = [[[NSString alloc] initWithBytes:w.data() length:w.size() encoding:c.encoding] autorelease];
        if (!word) word = [[[NSString alloc] initWithBytes:w.data() length:w.size() encoding:NSISOLatin1StringEncoding] autorelease];
        if (word.length < 3) continue;
        NSString *pattern = [NSString stringWithFormat:@"(?<![\\p{L}\\p{N}])%@(?![\\p{L}\\p{N}])", [NSRegularExpression escapedPatternForString:word]];
        NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pattern options:NSRegularExpressionCaseInsensitive error:NULL];
        if (re) s = [re stringByReplacingMatchesInString:s options:0 range:NSMakeRange(0, s.length) withTemplate:@""];
    }
    if ([s isEqualToString:orig]) return false;
    while ([s rangeOfString:@"  "].location != NSNotFound) s = [s stringByReplacingOccurrencesOfString:@"  " withString:@" "];
    s = [s stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" -_,;/^"]];
    NSData *d = [s dataUsingEncoding:c.encoding allowLossyConversion:YES];
    SetValue(de, std::string((const char *)d.bytes, d.length), ' ');
    return true;
}

static void Walk(const gdcm::File &F, gdcm::DataSet &ds, Context &c, bool top)
{
    std::vector<gdcm::Tag> remove;
    std::vector<gdcm::DataElement> replace;

    for (gdcm::DataSet::ConstIterator it = ds.Begin(); it != ds.End(); ++it) {
        const gdcm::Tag t = it->GetTag();
        if (top && c.userTags.count(t)) continue;
        if (t.IsPrivate()) { if (c.removePrivateTags) remove.push_back(t); continue; }

        Action a = ActionFor(t);
        if (a == kRemove) { remove.push_back(t); continue; }
        if (a == kEmpty) {
            if (!it->IsEmpty()) { gdcm::DataElement de = *it; de.Empty(); replace.push_back(de); }
            continue;
        }

        gdcm::VR vr = gdcm::DataSetHelper::ComputeVR(F, ds, t);
        if (vr == gdcm::VR::SQ) {
            gdcm::DataElement de = *it;
            gdcm::SmartPointer<gdcm::SequenceOfItems> sqi = de.GetValueAsSQ();
            if (!sqi) continue;
            de.SetValue(*sqi);
            if (de.GetVR() == gdcm::VR::OB) de.SetVR(gdcm::VR::UN);
            de.SetVLToUndefined();
            for (gdcm::SequenceOfItems::SizeType i = 1; i <= sqi->GetNumberOfItems(); ++i)
                Walk(F, sqi->GetItem(i).GetNestedDataSet(), c, false);
            replace.push_back(de);
        }
        else if (vr == gdcm::VR::UI && !IsClassUID(t)) {
            const gdcm::ByteValue *bv = it->GetByteValue();
            if (!bv) continue;
            std::string v = TrimValue(bv->GetPointer(), bv->GetLength());
            std::string m = MapUIDValue(v, c.salt);
            if (m != v) { gdcm::DataElement de = *it; SetValue(de, m, '\0'); replace.push_back(de); }
        }
        else if (a == kClean) {
            gdcm::DataElement de = *it;
            if (CleanDescriptor(de, c)) replace.push_back(de);
        }
    }
    for (const gdcm::Tag &t : remove) ds.Remove(t);
    for (const gdcm::DataElement &de : replace) ds.Replace(de);
}

static void PutString(gdcm::DataSet &ds, const gdcm::Tag &t, gdcm::VR vr, const std::string &v)
{
    gdcm::DataElement de(t);
    de.SetVR(vr);
    SetValue(de, v, ' ');
    ds.Replace(de);
}

// 1. BeginFile on the file as read (before the dialog's replacements overwrite name and ID)
// 2. the dialog's replacements
// 3. Deidentify, then write. userTags = tags replaced in the dialog (left as the user set them).
static void BeginFile(const gdcm::File &file, Context &c)
{
    CollectIdentifyingWords(file.GetDataSet(), c);
}

static Result Deidentify(gdcm::File &file, Context &c)
{
    Result r;
    gdcm::DataSet &ds = file.GetDataSet();

    // decide on burned-in text before anything is removed
    std::string burned = ValueOf(ds, T(0x0028,0x0301)), sopClass = ValueOf(ds, T(0x0008,0x0016)), modality = ValueOf(ds, T(0x0008,0x0060));
    std::string imageType = ValueOf(ds, T(0x0008,0x0008));
    r.mayHaveBurnedInText = burned == "YES"
        || sopClass.rfind("1.2.840.10008.5.1.4.1.1.7", 0) == 0                    // secondary capture (dose screens, screenshots) + VL photos
        || modality == "US" || modality == "SC" || modality == "OT" || modality == "XC" || modality == "ES" || modality == "DOC"
        || imageType.find("SCREEN") != std::string::npos;

    Walk(file, ds, c, true);
    r.studyDescription = ValueOf(ds, T(0x0008,0x1030));
    r.seriesDescription = ValueOf(ds, T(0x0008,0x103E));
    r.encoding = c.encoding;

    PutString(ds, T(0x0012,0x0062), gdcm::VR::CS, "YES");
    PutString(ds, T(0x0012,0x0063), gdcm::VR::LO,
              "SekhVet PS3.15 E.1 Basic Profile\\Retain Patient Characteristics\\Retain Dates unless replaced\\Clean Descriptors");

    // file meta: new SOP Instance UID, no AE titles of the sending station, no private meta
    gdcm::FileMetaInformation &h = file.GetHeader();
    std::string sop = ValueOf(ds, T(0x0008,0x0018));
    if (!sop.empty() && h.FindDataElement(T(0x0002,0x0003))) {
        gdcm::DataElement de = h.GetDataElement(T(0x0002,0x0003));
        SetValue(de, sop, '\0');
        h.Replace(de);
    }
    const gdcm::Tag metaRemove[] = { T(0x0002,0x0016), T(0x0002,0x0017), T(0x0002,0x0018), T(0x0002,0x0100), T(0x0002,0x0102) };
    for (const gdcm::Tag &t : metaRemove) h.Remove(t);
    return r;
}

// Installation salt for the UID mapping, created once and kept in the preferences
static NSData *InstallationSalt(void)
{
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSData *salt = [d dataForKey:@"SekhmetAnonymizationUIDSalt"];
    if (salt.length >= 16) return salt;
    NSMutableData *m = [NSMutableData dataWithLength:32];
    arc4random_buf(m.mutableBytes, 32);   // ChaCha20 from the kernel entropy pool
    [d setObject:m forKey:@"SekhmetAnonymizationUIDSalt"];
    return m;
}

} // namespace sekhvet_deid

#endif
