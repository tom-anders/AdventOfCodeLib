#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub enum OneOrTwo<T> {
    One(T),
    Two(T, T),
}

impl<T> OneOrTwo<T> {
    pub fn iter(&self) -> Iter<'_, T> {
        Iter { item: self, idx: 0 }
    }
}

pub struct Iter<'a, T> {
    item: &'a OneOrTwo<T>,
    idx: u8,
}

fn size_hint<T>(item: &OneOrTwo<T>) -> (usize, Option<usize>) {
    match item {
        OneOrTwo::One(_) => (1, Some(1)),
        OneOrTwo::Two(_, _) => (2, Some(2)),
    }
}

impl<'a, T> Iterator for Iter<'a, T> {
    type Item = &'a T;

    fn next(&mut self) -> Option<Self::Item> {
        use OneOrTwo::{One, Two};

        self.idx += 1;

        match (self.item, self.idx) {
            (One(t), 1) | (Two(t, _), 1) | (Two(_, t), 2) => Some(t),
            _ => None,
        }
    }

    fn size_hint(&self) -> (usize, Option<usize>) {
        size_hint(self.item)
    }
}

impl<T> IntoIterator for OneOrTwo<T>
where
    T: Default,
{
    type Item = T;

    type IntoIter = IntoIter<T>;

    fn into_iter(self) -> Self::IntoIter {
        Self::IntoIter { item: self, idx: 0 }
    }
}

pub struct IntoIter<T> {
    item: OneOrTwo<T>,
    idx: u8,
}

impl<T> Iterator for IntoIter<T>
where
    T: Default,
{
    type Item = T;

    fn next(&mut self) -> Option<Self::Item> {
        use OneOrTwo::{One, Two};

        self.idx += 1;

        match (&mut self.item, self.idx) {
            (One(t), 1) | (Two(t, _), 1) | (Two(_, t), 2) => Some(std::mem::take(t)),
            _ => None,
        }
    }

    fn size_hint(&self) -> (usize, Option<usize>) {
        size_hint(&self.item)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use itertools::Itertools;
    use OneOrTwo::*;

    #[test]
    fn iter() {
        assert_eq!(One(1).iter().copied().collect_vec(), vec![1]);
        assert_eq!(Two(2, 3).iter().copied().collect_vec(), vec![2, 3]);
    }

    #[test]
    fn flatten() {
        assert_eq!(vec![One(1), Two(2, 3)].into_iter().flatten().collect_vec(), vec![1, 2, 3]);
    }
}
