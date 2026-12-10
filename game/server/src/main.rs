use std::collections::HashMap;
use std::env;
use std::fs::{self, File};
use std::io::{self, BufRead, BufReader, Read, Write};
use std::net::{TcpListener, TcpStream};
use std::path::PathBuf;
use std::time::{Duration, Instant};

const ADDRESS: &str = "127.0.0.1:4766";
const BEACON_X: f32 = 0.0;
const BEACON_Z: f32 = -3.0;
const INTERACTION_RADIUS: f32 = 1.7;
// One durable record represents both the changed beacon and the historical fact.
const BEACON_EVENT: &str = "beacon-restored|relay-01|v1\n";

struct Player {
    x: f32,
    z: f32,
    last_move: Option<Instant>,
}

impl Player {
    fn spawn() -> Self {
        Self {
            x: 0.0,
            z: 6.0,
            last_move: None,
        }
    }

    fn move_by(&mut self, dx: f32, dz: f32) {
        let now = Instant::now();
        if self
            .last_move
            .is_some_and(|last| now.duration_since(last) < Duration::from_millis(75))
        {
            return;
        }
        self.last_move = Some(now);
        let distance = dx.hypot(dz);
        self.x = (self.x + dx / distance * 0.48).clamp(-8.0, 8.0);
        self.z = (self.z + dz / distance * 0.48).clamp(-8.0, 8.0);
    }

    fn at_beacon(&self) -> bool {
        (self.x - BEACON_X).hypot(self.z - BEACON_Z) <= INTERACTION_RADIUS
    }
}

struct World {
    path: PathBuf,
    beacon_restored: bool,
    players: HashMap<u64, Player>,
    next_session: u64,
}

impl World {
    fn load(path: PathBuf) -> io::Result<Self> {
        let beacon_restored = match fs::read_to_string(&path) {
            Ok(event) if event == BEACON_EVENT => true,
            Ok(_) => {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    "Unknown world record",
                ))
            }
            Err(error) if error.kind() == io::ErrorKind::NotFound => false,
            Err(error) => return Err(error),
        };
        Ok(Self {
            path,
            beacon_restored,
            players: HashMap::new(),
            next_session: 1,
        })
    }

    fn restore_beacon(&mut self) -> io::Result<()> {
        let temporary_path = self.path.with_extension("pending");
        let mut file = File::create(&temporary_path)?;
        file.write_all(BEACON_EVENT.as_bytes())?;
        file.sync_all()?;
        fs::rename(temporary_path, &self.path)?;
        self.beacon_restored = true;
        Ok(())
    }

    fn view(&self, session: u64, status: &str) -> String {
        let player = &self.players[&session];
        let event = if self.beacon_restored {
            "\"beacon-restored-v1\""
        } else {
            "null"
        };
        format!(
            "{{\"status\":\"{status}\",\"session\":{session},\"x\":{},\"z\":{},\"near\":{},\"event\":{event}}}\n",
            player.x, player.z, player.at_beacon()
        )
    }

    fn request(&mut self, request: &str) -> io::Result<String> {
        let fields: Vec<_> = request.split_ascii_whitespace().collect();
        if fields.as_slice() == ["JOIN"] {
            // This prototype uses a single local player session.
            self.players.clear();
            let session = self.next_session;
            self.next_session += 1;
            self.players.insert(session, Player::spawn());
            return Ok(self.view(session, "state"));
        }
        let Some(session) = fields.get(1).and_then(|field| field.parse::<u64>().ok()) else {
            return Ok(error_response("invalid"));
        };
        let Some(player) = self.players.get_mut(&session) else {
            return Ok(error_response("reconnect"));
        };
        match fields.as_slice() {
            ["MOVE", _, dx, dz] => {
                let direction = dx.parse::<f32>().ok().zip(dz.parse::<f32>().ok());
                let Some((dx, dz)) = direction.filter(|(dx, dz)| {
                    (-1.0..=1.0).contains(dx) && (-1.0..=1.0).contains(dz) && dx.hypot(*dz) >= 0.001
                }) else {
                    return Ok(self.view(session, "invalid"));
                };
                player.move_by(dx, dz);
                Ok(self.view(session, "state"))
            }
            ["ACTIVATE", _] if self.beacon_restored => Ok(self.view(session, "confirmed")),
            ["ACTIVATE", _] if player.at_beacon() => {
                self.restore_beacon()?;
                Ok(self.view(session, "confirmed"))
            }
            ["ACTIVATE", _] => Ok(self.view(session, "out_of_range")),
            _ => Ok(self.view(session, "invalid")),
        }
    }
}

fn error_response(status: &str) -> String {
    format!("{{\"status\":\"{status}\"}}\n")
}

fn handle(stream: &mut TcpStream, world: &mut World) -> io::Result<()> {
    stream.set_read_timeout(Some(Duration::from_millis(500)))?;
    stream.set_write_timeout(Some(Duration::from_millis(500)))?;
    let mut message = String::new();
    BufReader::new((&mut *stream).take(128)).read_line(&mut message)?;
    if !message.ends_with('\n') {
        return stream.write_all(error_response("invalid").as_bytes());
    }
    let response = match world.request(&message) {
        Ok(response) => response,
        Err(error) => {
            eprintln!("Could not save the beacon: {error}");
            error_response("save_failed")
        }
    };
    stream.write_all(response.as_bytes())
}

fn main() -> io::Result<()> {
    let mut args = env::args_os().skip(1);
    let address = args.next().unwrap_or_else(|| ADDRESS.into());
    let path = args
        .next()
        .map(PathBuf::from)
        .unwrap_or_else(|| "the-void.world".into());
    let listener = TcpListener::bind(address.to_string_lossy().as_ref())?;
    let mut world = World::load(path)?;
    println!("The Void listening on {}", listener.local_addr()?);
    for stream in listener.incoming() {
        match stream.and_then(|mut stream| handle(&mut stream, &mut world)) {
            Ok(()) => {}
            Err(error) => eprintln!("Connection ended: {error}"),
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_world(case: &str) -> io::Result<World> {
        let path = env::temp_dir().join(format!("the-void-{}-{case}.world", std::process::id()));
        World::load(path)
    }

    fn approach_beacon(world: &mut World) -> io::Result<()> {
        for _ in 0..16 {
            world.players.get_mut(&1).unwrap().last_move = None;
            world.request("MOVE 1 0 -1")?;
        }
        Ok(())
    }

    #[test]
    fn only_an_in_range_interaction_persists_and_is_idempotent() -> io::Result<()> {
        let mut world = test_world("persist")?;
        world.request("JOIN")?;
        assert!(world.request("ACTIVATE 1")?.contains("out_of_range"));
        assert!(!world.path.exists());

        approach_beacon(&mut world)?;
        let first = world.request("ACTIVATE 1")?;
        assert!(first.contains("confirmed"));
        assert_eq!(world.request("ACTIVATE 1")?, first);
        assert_eq!(fs::read_to_string(&world.path)?, BEACON_EVENT);

        let mut restarted = World::load(world.path.clone())?;
        assert!(restarted.request("JOIN")?.contains("beacon-restored-v1"));
        fs::remove_file(world.path)?;
        Ok(())
    }

    #[test]
    fn failed_write_does_not_confirm_the_event() -> io::Result<()> {
        let mut world = test_world("missing-parent")?;
        world.path = world.path.join("world");
        world.request("JOIN")?;
        approach_beacon(&mut world)?;
        assert!(world.request("ACTIVATE 1").is_err());
        assert!(world.request("JOIN")?.contains("\"event\":null"));
        Ok(())
    }

    #[test]
    fn camera_relative_direction_preserves_movement_speed() -> io::Result<()> {
        let mut world = test_world("camera")?;
        world.request("JOIN")?;
        assert!(world.request("MOVE 1 NaN 0")?.contains("invalid"));
        assert!(world.request("MOVE 1 0.00001 0")?.contains("invalid"));
        assert!(world.request("MOVE 1 1.01 0")?.contains("invalid"));
        assert!(world.request("MOVE 1 0.6 -0.8")?.contains("state"));
        let player = &world.players[&1];
        assert!((player.x - 0.288).abs() < 0.0001);
        assert!((player.z - 5.616).abs() < 0.0001);
        Ok(())
    }
}
