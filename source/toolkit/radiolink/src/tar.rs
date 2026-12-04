// tar.rs - radiolink's reader of the tar files a backup holds (files\storage.tar, files\sbdata.tar, written by the radio's BusyBox tar): each entry's path, kind and content, the GNU long names included; and a small writer, for the tests and for nothing else.

/// What one entry of a tar file is.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    File,
    Dir,
    Link,
    Other,
}

/// One entry: its path as the radio wrote it, without the leading "./" ("etc/ar6000/VERSION"), its kind and content.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Entry {
    pub path: String,
    pub kind: Kind,
    pub data: Vec<u8>,
}

fn field(block: &[u8], from: usize, len: usize) -> String {
    let raw = &block[from..from + len];
    let end = raw.iter().position(|&b| b == 0).unwrap_or(len);
    String::from_utf8_lossy(&raw[..end]).to_string()
}

fn octal(block: &[u8], from: usize, len: usize) -> Option<usize> {
    let s = field(block, from, len);
    let s = s.trim_matches(|c: char| c == ' ' || c == '\0');
    if s.is_empty() {
        return Some(0);
    }
    usize::from_str_radix(s, 8).ok()
}

fn clean(path: &str) -> String {
    let p = path.trim_start_matches("./").trim_end_matches('/');
    if p == "." { String::new() } else { p.to_string() }
}

/// Every entry of a tar file, in order; an error when the file is not a whole tar file.
pub fn read(data: &[u8]) -> Result<Vec<Entry>, String> {
    let mut out = Vec::new();
    let mut at = 0;
    let mut long: Option<String> = None;
    while at + 512 <= data.len() {
        let block = &data[at..at + 512];
        if block.iter().all(|&b| b == 0) {
            return Ok(out);
        }
        let size = octal(block, 124, 12).ok_or("a tar header has a size that cannot be read")?;
        let flag = block[156];
        let start = at + 512;
        let end = start + size;
        if end > data.len() {
            return Err("the tar file ends inside an entry".to_string());
        }
        let body = &data[start..end];
        at = start + size.div_ceil(512) * 512;
        let mut name = field(block, 0, 100);
        let prefix = if &block[257..262] == b"ustar" { field(block, 345, 155) } else { String::new() };
        if !prefix.is_empty() {
            name = format!("{prefix}/{name}");
        }
        match flag {
            // a GNU long name: the next entry's whole path
            b'L' => {
                let end = body.iter().position(|&b| b == 0).unwrap_or(body.len());
                long = Some(String::from_utf8_lossy(&body[..end]).to_string());
                continue;
            }
            b'K' | b'x' | b'g' => continue,
            _ => {}
        }
        let path = clean(&long.take().unwrap_or(name));
        let kind = match flag {
            b'0' | 0 | b'7' => Kind::File,
            b'5' => Kind::Dir,
            b'2' | b'1' => Kind::Link,
            _ => Kind::Other,
        };
        if path.is_empty() {
            continue;
        }
        out.push(Entry { path, kind, data: if kind == Kind::File { body.to_vec() } else { Vec::new() } });
    }
    Err("the tar file has no end".to_string())
}

/// A tar file holding `files` (path, content) and `dirs`, as BusyBox writes one ("./" before every path); for tests.
pub fn write(dirs: &[&str], files: &[(&str, &[u8])]) -> Vec<u8> {
    fn header(path: &str, size: usize, flag: u8) -> Vec<u8> {
        let mut h = vec![0u8; 512];
        let name = format!("./{path}");
        h[..name.len()].copy_from_slice(name.as_bytes());
        h[100..107].copy_from_slice(b"0000644");
        h[124..135].copy_from_slice(format!("{:011o}", size).as_bytes());
        h[156] = flag;
        h[257..263].copy_from_slice(b"ustar\0");
        h[148..156].copy_from_slice(b"        ");
        let sum: u32 = h.iter().map(|&b| b as u32).sum();
        h[148..155].copy_from_slice(format!("{:06o}\0", sum).as_bytes());
        h
    }
    let mut out = Vec::new();
    for d in dirs {
        out.extend(header(&format!("{d}/"), 0, b'5'));
    }
    for (p, data) in files {
        let mut name_block = Vec::new();
        if p.len() + 2 > 100 {
            let mut body = p.as_bytes().to_vec();
            body.push(0);
            name_block.extend(header("././@LongLink", body.len(), b'L'));
            body.resize(body.len().div_ceil(512) * 512, 0);
            name_block.extend(body);
        }
        out.extend(name_block);
        out.extend(header(if p.len() + 2 > 100 { &p[..90] } else { p }, data.len(), b'0'));
        let mut body = data.to_vec();
        body.resize(body.len().div_ceil(512) * 512, 0);
        out.extend(body);
    }
    out.extend(vec![0u8; 1024]);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_what_it_writes() {
        let long = format!("etc/{}/file", "x".repeat(120));
        let t = write(&["etc", "etc/ar6000"], &[("etc/ar6000/VERSION", b"2.2.1.380_hf\n"), (long.as_str(), b"long"), ("empty", b"")]);
        let e = read(&t).unwrap();
        assert_eq!(e.len(), 5);
        assert_eq!((e[0].path.as_str(), e[0].kind), ("etc", Kind::Dir));
        assert_eq!(e[2].path, "etc/ar6000/VERSION");
        assert_eq!(e[2].data, b"2.2.1.380_hf\n");
        assert_eq!(e[3].path, long);
        assert_eq!(e[4].data, b"");
        assert!(read(&t[..t.len() - 1100]).is_err());
        assert!(read(&t[..700]).is_err());
    }
}
