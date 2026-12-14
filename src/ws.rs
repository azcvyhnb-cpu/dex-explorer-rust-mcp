use std::io::{self, Read, Write};
use std::net::TcpStream;
use std::sync::{Arc, Mutex};

const MAX_PAYLOAD: usize = 512 * 1024;

#[derive(Clone)]
pub struct WsWriter {
    stream: Arc<Mutex<TcpStream>>,
}

impl WsWriter {
    pub fn new(stream: TcpStream) -> Self {
        Self {
            stream: Arc::new(Mutex::new(stream)),
        }
    }

    pub fn send_text(&self, text: &str) -> io::Result<()> {
        self.send_frame(0x81, text.as_bytes())
    }

    pub fn send_pong(&self, payload: &[u8]) -> io::Result<()> {
        self.send_frame(0x8A, payload)
    }

    pub fn send_close(&self, code: u16, reason: &str) {
        let mut body = Vec::with_capacity(2 + reason.len());
        body.extend_from_slice(&code.to_be_bytes());
        body.extend_from_slice(reason.as_bytes());
        let _ = self.send_frame(0x88, &body);
        if let Ok(s) = self.stream.lock() {
            let _ = s.shutdown(std::net::Shutdown::Both);
        }
    }

    fn send_frame(&self, first_byte: u8, payload: &[u8]) -> io::Result<()> {
        let len = payload.len();
        let mut header = Vec::with_capacity(10);
        header.push(first_byte);
        if len < 126 {
            header.push(len as u8);
        } else if len <= 65535 {
            header.push(126);
            header.extend_from_slice(&(len as u16).to_be_bytes());
        } else {
            header.push(127);
            header.extend_from_slice(&(len as u64).to_be_bytes());
        }
        let mut s = self
            .stream
            .lock()
            .map_err(|_| io::Error::new(io::ErrorKind::Other, "lock poisoned"))?;
        s.write_all(&header)?;
        s.write_all(payload)?;
        s.flush()
    }
}

pub enum WsEvent {
    Text(String),
    Ping(Vec<u8>),
    Pong,
    Close,
}

pub fn read_ws_message(stream: &mut TcpStream) -> io::Result<WsEvent> {
    let mut assembled = Vec::new();
    let mut is_text = true;

    loop {
        let mut hdr = [0u8; 2];
        stream.read_exact(&mut hdr)?;
        let fin = (hdr[0] & 0x80) != 0;
        let opcode = hdr[0] & 0x0F;
        let masked = (hdr[1] & 0x80) != 0;
        let mut len = (hdr[1] & 0x7F) as usize;

        if len == 126 {
            let mut b = [0u8; 2];
            stream.read_exact(&mut b)?;
            len = u16::from_be_bytes(b) as usize;
        } else if len == 127 {
            let mut b = [0u8; 8];
            stream.read_exact(&mut b)?;
            len = u64::from_be_bytes(b) as usize;
        }

        if len > MAX_PAYLOAD || assembled.len() + len > MAX_PAYLOAD {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "WebSocket payload limit exceeded",
            ));
        }

        let mut mask = [0u8; 4];
        if masked {
            stream.read_exact(&mut mask)?;
        }

        let mut data = vec![0u8; len];
        if len > 0 {
            stream.read_exact(&mut data)?;
        }
        if masked {
            for (i, byte) in data.iter_mut().enumerate() {
                *byte ^= mask[i & 3];
            }
        }

        match opcode {
            0x8 => return Ok(WsEvent::Close),
            0x9 => return Ok(WsEvent::Ping(data)),
            0xA => return Ok(WsEvent::Pong),
            0x1 => {
                is_text = true;
                assembled.extend_from_slice(&data);
                if fin {
                    let s = String::from_utf8(assembled).map_err(|_| {
                        io::Error::new(io::ErrorKind::InvalidData, "Invalid UTF-8")
                    })?;
                    return Ok(WsEvent::Text(s));
                }
            }
            0x2 => {
                is_text = false;
                assembled.extend_from_slice(&data);
                if fin {
                    let s = String::from_utf8_lossy(&assembled).into_owned();
                    return Ok(WsEvent::Text(s));
                }
            }
            0x0 => {
                assembled.extend_from_slice(&data);
                if fin {
                    let s = if is_text {
                        String::from_utf8(assembled).map_err(|_| {
                            io::Error::new(io::ErrorKind::InvalidData, "Invalid UTF-8")
                        })?
                    } else {
                        String::from_utf8_lossy(&assembled).into_owned()
                    };
                    return Ok(WsEvent::Text(s));
                }
            }
            _ => {}
        }
    }
}
