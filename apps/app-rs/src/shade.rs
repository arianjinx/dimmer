//! The pure model, the same rules as ShadeCore's `Shade` and `Duty`.

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Action {
    Toggle,
    Brighter,
    Dimmer,
}

impl Action {
    pub const ALL: [Action; 3] = [Action::Toggle, Action::Brighter, Action::Dimmer];

    pub fn key(self) -> &'static str {
        match self {
            Action::Toggle => "toggle",
            Action::Brighter => "brighter",
            Action::Dimmer => "dimmer",
        }
    }
}

pub const LOWEST: f64 = 0.1;
pub const STEP_CHOICES: [i64; 3] = [5, 10, 20];
/// An overlay at or below this opacity changes nothing a person can see, so it leaves the screen.
pub const INVISIBLE_ALPHA: f64 = 0.001;

#[derive(Clone, Copy, PartialEq, Debug)]
pub struct Shade {
    brightness: f64,
    pub enabled: bool,
}

impl Shade {
    pub fn new(brightness: f64, enabled: bool) -> Self {
        Shade {
            brightness: clamp(brightness),
            enabled,
        }
    }

    pub fn brightness(self) -> f64 {
        self.brightness
    }

    pub fn set_brightness(&mut self, value: f64) {
        self.brightness = clamp(value);
    }

    pub fn dim_alpha(self) -> f64 {
        if self.enabled { 1.0 - self.brightness } else { 0.0 }
    }

    pub fn needs_overlay(self) -> bool {
        self.dim_alpha() > INVISIBLE_ALPHA
    }

    /// Moves to the next of `steps` evenly spaced levels, snapping from any position.
    /// Brighter and dimmer turn the shade on, so the key always does what it says.
    pub fn step(&mut self, action: Action, steps: i64) {
        let brighter = match action {
            Action::Toggle => {
                self.enabled = !self.enabled;
                return;
            }
            Action::Brighter => true,
            Action::Dimmer => false,
        };
        self.enabled = true;
        let span = 1.0 - LOWEST;
        let n = steps.max(1) as f64;
        let position = (self.brightness - LOWEST) / span * n;
        let epsilon = 1e-9;
        let next = if brighter {
            (position + epsilon).floor() + 1.0
        } else {
            (position - epsilon).ceil() - 1.0
        };
        self.set_brightness(LOWEST + next / n * span);
    }
}

fn clamp(v: f64) -> f64 {
    if v.is_finite() { v.clamp(LOWEST, 1.0) } else { 1.0 }
}

/// Docked means every active screen is external. With no active screen, as mid-reconfiguration, it is unknown.
pub fn is_docked(built_in: &[bool]) -> Option<bool> {
    if built_in.is_empty() {
        None
    } else {
        Some(!built_in.contains(&true))
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub struct Duty {
    pub show_always: bool,
    docked: Option<bool>,
}

impl Duty {
    pub fn new(show_always: bool) -> Self {
        Duty {
            show_always,
            docked: None,
        }
    }

    pub fn screens_changed(&mut self, built_in: &[bool]) {
        if let Some(now) = is_docked(built_in) {
            self.docked = Some(now);
        }
    }

    pub fn on_duty(self) -> bool {
        self.show_always || self.docked == Some(true)
    }

    pub fn overlay_alpha(self, shade: Shade) -> f64 {
        if self.on_duty() { shade.dim_alpha() } else { 0.0 }
    }
}

/// Red, green and blue of the shade's tint; an unknown saved value falls back to black.
pub fn tint_rgb(saved: Option<&str>) -> (f64, f64, f64) {
    match saved {
        Some("warm") => (0.35, 0.18, 0.02),
        Some("amber") => (0.55, 0.3, 0.0),
        Some("red") => (0.5, 0.0, 0.0),
        _ => (0.0, 0.0, 0.0),
    }
}

#[cfg(test)]
mod properties {
    use super::*;

    /// A fixed-seed generator, so every run checks the same inputs.
    struct Rng(u64);
    impl Rng {
        fn next(&mut self) -> u64 {
            self.0 ^= self.0 << 13;
            self.0 ^= self.0 >> 7;
            self.0 ^= self.0 << 17;
            self.0
        }
        fn unit(&mut self) -> f64 {
            (self.next() >> 11) as f64 / (1u64 << 53) as f64
        }
        fn action(&mut self) -> Action {
            Action::ALL[(self.next() % 3) as usize]
        }
        fn steps(&mut self) -> i64 {
            STEP_CHOICES[(self.next() % 3) as usize]
        }
    }

    fn shades(rng: &mut Rng) -> impl Iterator<Item = Shade> + '_ {
        (0..2000).map(move |_| Shade::new(rng.unit() * 1.4 - 0.2, rng.next().is_multiple_of(2)))
    }

    #[test]
    fn brightness_stays_in_range() {
        let mut rng = Rng(7);
        let mut shade = Shade::new(1.0, true);
        for _ in 0..20_000 {
            match rng.next() % 4 {
                0 => shade.set_brightness(rng.unit() * 3.0 - 1.0),
                _ => shade.step(rng.action(), rng.steps()),
            }
            assert!((LOWEST..=1.0).contains(&shade.brightness()), "{shade:?}");
        }
        assert_eq!(Shade::new(f64::NAN, true).brightness(), 1.0);
    }

    #[test]
    fn alpha_follows_brightness() {
        let mut rng = Rng(11);
        for shade in shades(&mut rng) {
            let want = if shade.enabled { 1.0 - shade.brightness() } else { 0.0 };
            assert_eq!(shade.dim_alpha(), want);
            assert!(shade.dim_alpha() <= 0.9 + 1e-12);
        }
    }

    #[test]
    fn steps_move_one_way() {
        let mut rng = Rng(13);
        let all: Vec<Shade> = shades(&mut rng).collect();
        for shade in all {
            let steps = rng.steps();
            let (mut up, mut down) = (shade, shade);
            up.step(Action::Brighter, steps);
            down.step(Action::Dimmer, steps);
            assert!(up.brightness() >= shade.brightness() && down.brightness() <= shade.brightness());
        }
    }

    #[test]
    fn steps_reach_the_ends() {
        let mut rng = Rng(17);
        for shade in shades(&mut rng) {
            for steps in STEP_CHOICES {
                let (mut up, mut down) = (shade, shade);
                for _ in 0..steps {
                    up.step(Action::Brighter, steps);
                    down.step(Action::Dimmer, steps);
                }
                assert!((up.brightness() - 1.0).abs() < 1e-9 && (down.brightness() - LOWEST).abs() < 1e-9);
                let mut one = Shade::new(LOWEST, true);
                one.step(Action::Brighter, steps);
                assert!((one.brightness() - (LOWEST + (1.0 - LOWEST) / steps as f64)).abs() < 1e-9);
            }
        }
    }

    #[test]
    fn keys_turn_the_shade_on() {
        let mut rng = Rng(19);
        let all: Vec<Shade> = shades(&mut rng).collect();
        for shade in all {
            let steps = rng.steps();
            for action in [Action::Brighter, Action::Dimmer] {
                let mut s = shade;
                s.step(action, steps);
                assert!(s.enabled);
            }
            let mut t = shade;
            t.step(Action::Toggle, steps);
            assert_eq!((t.enabled, t.brightness()), (!shade.enabled, shade.brightness()));
        }
    }

    #[test]
    fn duty_needs_external_screens_only() {
        let mut duty = Duty::new(false);
        assert!(!duty.on_duty());
        duty.screens_changed(&[false, false]);
        assert!(duty.on_duty());
        duty.screens_changed(&[]);
        assert!(duty.on_duty());
        duty.screens_changed(&[true, false]);
        assert!(!duty.on_duty());
        assert_eq!(duty.overlay_alpha(Shade::new(0.5, true)), 0.0);
    }
}
