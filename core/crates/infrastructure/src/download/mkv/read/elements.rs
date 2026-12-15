use std::io::{self, BufReader, Read, Seek, SeekFrom};

pub const UNKNOWN_SIZE: u64 = u64::MAX;
const LONGEST_ID: usize = 4;
const LONGEST_SIZE: usize = 8;
const BUFFER: usize = 64 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Header {
    pub id: u32,
    pub size: u64,
    pub body_at: u64,
}

impl Header {
    pub fn end(&self) -> Option<u64> {
        (self.size != UNKNOWN_SIZE).then(|| self.body_at + self.size)
    }
}

pub fn invalid(reason: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, reason.to_string())
}

pub struct Walker<R> {
    inner: BufReader<R>,
    at: u64,
}

impl<R: Read + Seek> Walker<R> {
    pub fn new(inner: R) -> io::Result<Self> {
        let mut inner = BufReader::with_capacity(BUFFER, inner);
        inner.seek(SeekFrom::Start(0))?;
        Ok(Self { inner, at: 0 })
    }

    pub fn position(&self) -> u64 {
        self.at
    }

    pub fn read_exact(&mut self, buffer: &mut [u8]) -> io::Result<()> {
        self.inner.read_exact(buffer)?;
        self.at += buffer.len() as u64;
        Ok(())
    }

    fn byte(&mut self) -> io::Result<u8> {
        let mut byte = [0u8; 1];
        self.read_exact(&mut byte)?;
        Ok(byte[0])
    }

    pub fn seek_to(&mut self, target: u64) -> io::Result<()> {
        let delta = i64::try_from(target).map_err(|_| invalid("offset too large"))?
            - i64::try_from(self.at).map_err(|_| invalid("offset too large"))?;
        self.inner.seek_relative(delta)?;
        self.at = target;
        Ok(())
    }

    pub fn header(&mut self) -> io::Result<Header> {
        let first = self.byte()?;
        let mut id = u32::from(first);
        for _ in 1..varint_length(first, LONGEST_ID)? {
            id = (id << 8) | u32::from(self.byte()?);
        }
        let first = self.byte()?;
        let mut rest = vec![0u8; varint_length(first, LONGEST_SIZE)? - 1];
        self.read_exact(&mut rest)?;
        Ok(Header {
            id,
            size: size_from(first, &rest),
            body_at: self.at,
        })
    }

    pub fn skip(&mut self, header: &Header) -> io::Result<()> {
        let end = header
            .end()
            .ok_or_else(|| invalid("cannot skip an unsized element"))?;
        self.seek_to(end)
    }

    pub fn body(&mut self, header: &Header, limit: u64) -> io::Result<Vec<u8>> {
        if header.size > limit {
            return Err(invalid("element too large"));
        }
        let mut body = vec![0u8; header.size as usize];
        self.read_exact(&mut body)?;
        Ok(body)
    }

    pub fn uint(&mut self, header: &Header) -> io::Result<u64> {
        Ok(uint_of(&self.body(header, 8)?))
    }

    fn starts_with(&mut self, start: u64, id: u32, first_child: u32) -> io::Result<bool> {
        self.seek_to(start)?;
        let fits = self.header()?.id == id && self.header()?.id == first_child;
        self.seek_to(start)?;
        Ok(fits)
    }

    pub fn find_element(&mut self, from: u64, id: u32, first_child: u32) -> io::Result<()> {
        self.seek_to(from)?;
        let wanted = id.to_be_bytes();
        let mut window = [0u8; 4];
        let mut seen = 0usize;
        loop {
            window.rotate_left(1);
            window[3] = self.byte()?;
            seen += 1;
            if seen < window.len() || window != wanted {
                continue;
            }
            let start = self.at - window.len() as u64;
            if self.starts_with(start, id, first_child)? {
                return Ok(());
            }
            self.seek_to(start + 1)?;
            window = [0u8; 4];
            seen = 0;
        }
    }
}

fn varint_length(first: u8, longest: usize) -> io::Result<usize> {
    let length = first.leading_zeros() as usize + 1;
    if length > longest {
        return Err(invalid("bad EBML varint"));
    }
    Ok(length)
}

pub fn size_from(first: u8, rest: &[u8]) -> u64 {
    let length = rest.len() + 1;
    let marker_free = u64::from(first) & ((1u64 << (8 - length)) - 1);
    let value = rest
        .iter()
        .fold(marker_free, |value, byte| (value << 8) | u64::from(*byte));
    let all_ones = (1u64 << (7 * length)) - 1;
    if value == all_ones {
        UNKNOWN_SIZE
    } else {
        value
    }
}

pub fn uint_of(body: &[u8]) -> u64 {
    body.iter()
        .fold(0, |value, byte| (value << 8) | u64::from(*byte))
}

pub fn varint_of(bytes: &[u8]) -> Option<(u64, usize)> {
    let first = *bytes.first()?;
    let length = varint_length(first, LONGEST_SIZE).ok()?;
    let rest = bytes.get(1..length)?;
    Some((size_from(first, rest), length))
}

pub fn is_end_of_file(error: &io::Error) -> bool {
    error.kind() == io::ErrorKind::UnexpectedEof
}
