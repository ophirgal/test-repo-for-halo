import { useState } from 'react';

export default function App() {
  const [count, setCount] = useState(0);
  const [todos, setTodos] = useState(['Try the Halo preview', 'Try the Halo shell']);
  const [draft, setDraft] = useState('');

  const add = (event) => {
    event.preventDefault();
    if (!draft.trim()) return;
    setTodos([...todos, draft.trim()]);
    setDraft('');
  };

  return (
    <main className="app">
      <h1>Toy React App</h1>
      <p className="sub">A tiny app for testing Halo's preview and shell.</p>

      <section className="card">
        <h2>Counter</h2>
        <button data-testid="counter" onClick={() => setCount(count + 1)}>
          Clicked {count} {count === 1 ? 'time' : 'times'}
        </button>
      </section>

      <section className="card">
        <h2>To-do</h2>
        <form onSubmit={add}>
          <input value={draft} onChange={(e) => setDraft(e.target.value)} placeholder="Add a to-do" />
          <button type="submit">Add</button>
        </form>
        <ul>
          {todos.map((todo, i) => (
            <li key={i}>
              {todo}
              <button className="link" onClick={() => setTodos(todos.filter((_, j) => j !== i))}>remove</button>
            </li>
          ))}
        </ul>
      </section>

      <footer className="footer">Built for Halo preview testing</footer>
    </main>
  );
}
