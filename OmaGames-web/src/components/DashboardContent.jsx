import SearchBar from './SearchBar';

export default function DashboardContent() {
    return (
        <>
            <div className="dashboard-header">
                <SearchBar 
                    value=""
                    onChange={() => {}}
                    placeholder="Recherche de joueur"
                />
            </div>

            <h1 className="dashboard-user-title">Tableau de bord</h1>
            <div className="content-placeholder">
                <p>Zone de graphiques et statistiques générales</p>
            </div>
        </>
    );
}
